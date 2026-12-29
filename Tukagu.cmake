# Include this file before target_link_libraries(my_app PRIVATE Tukagu::Core).
include_guard(GLOBAL)
find_program(TUKAGU_CLI NAMES tukagu)
if(NOT TUKAGU_CLI)
  message(FATAL_ERROR "Install the signed Tukagu CLI on PATH from https://tukagu.com/developers/#cli")
endif()
if(APPLE AND CMAKE_SYSTEM_NAME STREQUAL "Darwin")
  set(_tukagu_target universal-apple-darwin)
  set(_tukagu_file libtukagu_core.a)
  set(_tukagu_system "-framework Security" "-framework CoreFoundation" iconv)
elseif(MSVC AND CMAKE_SIZEOF_VOID_P EQUAL 8 AND NOT CMAKE_SYSTEM_PROCESSOR MATCHES "[Aa][Rr][Mm]")
  set(_tukagu_target x86_64-pc-windows-msvc)
  set(_tukagu_file tukagu_core.lib)
  set(_tukagu_system advapi32 bcrypt crypt32 dbghelp iphlpapi kernel32 ncrypt ntdll ole32
      oleaut32 secur32 shell32 user32 userenv ws2_32 windowsapp)
else()
  message(FATAL_ERROR "Tukagu supports macOS and Windows x64 MSVC")
endif()
# Resolve the application's pin even when CMake builds out of tree.
if(NOT DEFINED TUKAGU_PROJECT)
  set(TUKAGU_PROJECT "${CMAKE_CURRENT_SOURCE_DIR}")
endif()
if(NOT EXISTS "${TUKAGU_PROJECT}/tukagu.json")
  message(FATAL_ERROR "Run tukagu setup or set TUKAGU_PROJECT to the app root.")
endif()
get_filename_component(TUKAGU_PROJECT "${TUKAGU_PROJECT}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
# Track creation, deletion and edits, including switching outside the build directory.
set(_dev_file "${TUKAGU_PROJECT}/tukagu-dev.json")
file(GLOB _dev_input CONFIGURE_DEPENDS "${_dev_file}")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${TUKAGU_PROJECT}/tukagu.json" ${_dev_input})
execute_process(
  COMMAND "${TUKAGU_CLI}" verify "${TUKAGU_PROJECT}" --abi 3 --target "${_tukagu_target}" --format json
  RESULT_VARIABLE _tukagu_status OUTPUT_VARIABLE _tukagu_report OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT _tukagu_status STREQUAL "0")
  message(FATAL_ERROR "Tukagu verification failed")
endif()
string(JSON _verified GET "${_tukagu_report}" verified)
string(JSON _tukagu_dir GET "${_tukagu_report}" core_path)
string(JSON _mode GET "${_tukagu_report}" mode)
if(NOT _verified OR NOT _mode MATCHES "^(dev|prod)$" OR NOT IS_ABSOLUTE "${_tukagu_dir}")
  message(FATAL_ERROR "Update the CLI and run tukagu setup in ${TUKAGU_PROJECT}")
endif()
file(TO_CMAKE_PATH "${_tukagu_dir}" _tukagu_dir)
add_custom_target(tukagu_verify_sdk
  COMMAND "${TUKAGU_CLI}" verify "${TUKAGU_PROJECT}" --abi 3 --target "${_tukagu_target}" --expected-dir "${_tukagu_dir}"
  VERBATIM)
add_library(Tukagu::Core STATIC IMPORTED GLOBAL)
add_dependencies(Tukagu::Core tukagu_verify_sdk)
set_target_properties(Tukagu::Core PROPERTIES
  IMPORTED_LOCATION "${_tukagu_dir}/${_tukagu_file}"
  INTERFACE_INCLUDE_DIRECTORIES "${_tukagu_dir}/.."
  INTERFACE_LINK_LIBRARIES "${_tukagu_system}")
if(_mode STREQUAL "dev")
  # Supply the UTF-8 project path even in a packaged, out-of-tree application.
  string(HEX "${_dev_file}" _hex)
  string(REGEX REPLACE "(..)" "0x\\1," _bytes "${_hex}")
  if(CMAKE_C_COMPILER_LOADED)
    set(_ext c)
  else()
    set(_ext cpp)
  endif()
  set(_source "${CMAKE_CURRENT_BINARY_DIR}/tukagu-dev-path.${_ext}")
  file(CONFIGURE OUTPUT "${_source}" CONTENT [=[
#ifdef __cplusplus
extern "C"
#endif
const char *tukagu_dev_config_path(void) {
  static const unsigned char path[] = {@_bytes@0};
  return (const char *)path;
}
]=] @ONLY)
  set_property(TARGET Tukagu::Core APPEND PROPERTY INTERFACE_SOURCES "${_source}")
endif()
