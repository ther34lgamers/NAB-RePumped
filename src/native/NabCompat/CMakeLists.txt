# NabCompat native module (natives 737-746: config, gamepad, materials, UI scaling) for the OldUnreal 469e engine.
#
#   Linux x86-64 : cmake -S src/native/NabCompat -B build/cmake-linux-amd64
#   Linux arm64  : cmake -S src/native/NabCompat -B build/cmake-linux-arm64 -DCMAKE_TOOLCHAIN_FILE=cmake/linux-arm64.cmake
#   Windows x86  : cmake -S src/native/NabCompat -B build/cmake-win32 -A Win32            (Visual Studio, 32-bit: the
#                  469e Windows engine is 32-bit only), or clang-cl + xwin via cmake/windows-x86-clangcl.cmake
#   then         : cmake --build <dir> --config Release
#
# Engine binaries to link against (Core.so / Core.lib) come from OLDUNREAL_SDK (headers + import libs; the SDK
# tarball ships Core/Lib/Core.lib for Windows) and, on Linux, from the patch tree's System dir (Core.so).
# scripts/build-native.sh remains the dependency-free Linux path (no CMake needed).
cmake_minimum_required(VERSION 3.16)
project(NabCompat CXX)

# The repository root: the nearest folder above this one that holds the shared tools/uepkg.py (... here, src/... in the
# flat NAB-RePumped-Release layout).
set(_nab_root "${CMAKE_CURRENT_LIST_DIR}")
foreach(_i RANGE 8)
  if(EXISTS "${_nab_root}/tools/uepkg.py")
    break()
  endif()
  get_filename_component(_nab_root "${_nab_root}/.." ABSOLUTE)
endforeach()
set(OLDUNREAL_SDK "${_nab_root}/third_party/oldunreal-469e/sdk" CACHE PATH "OldUnreal 469e SDK (Core/Inc, Engine/Inc, Core/Lib)")
set(OLDUNREAL_SYSTEM_DIR "" CACHE PATH "Linux only: directory holding the engine's Core.so (System64 / SystemARM64)")

set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release)
endif()

set(NAB_SOURCES NabNatives.cpp NabUIScale.cpp NabMusic.cpp)
set(NAB_DEFS MOD_BUILD=1 UNICODE=1 _UNICODE=1 HAVE_PRAGMA_PACK=1 RELEASE _RELEASE NDEBUG)

# Headers: the SDK's, except for 32-bit clang-cl builds, which need a copy without alignas on FVector/FPlane/FCoords to pass
# them by value as MSVC does (see tools/win32_sdk_headers.py; real MSVC builds use the SDK as it is).
set(NAB_SDK_INC ${OLDUNREAL_SDK})
if(WIN32 AND CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
  find_package(Python3 REQUIRED COMPONENTS Interpreter)
  set(NAB_SDK_INC ${CMAKE_BINARY_DIR}/sdk-win32)
  execute_process(COMMAND ${Python3_EXECUTABLE} -I ${_nab_root}/tools/win32_sdk_headers.py ${OLDUNREAL_SDK} ${NAB_SDK_INC}
                  RESULT_VARIABLE NAB_SDK_RESULT)
  if(NOT NAB_SDK_RESULT EQUAL 0)
    message(FATAL_ERROR "tools/win32_sdk_headers.py failed")
  endif()
endif()

add_library(NabCompat MODULE ${NAB_SOURCES})
set_target_properties(NabCompat PROPERTIES PREFIX "")
target_include_directories(NabCompat PRIVATE ${NAB_SDK_INC}/Core/Inc ${NAB_SDK_INC}/Engine/Inc ${CMAKE_CURRENT_SOURCE_DIR} ${_nab_root}/src/native/common)

if(WIN32)
  # 32-bit Windows engine. Same flags as the SDK's own CMakeLists: wchar_t is NOT a builtin type (TCHAR binary compat),
  # 4-byte struct packing, SSE2.
  if(NOT CMAKE_SIZEOF_VOID_P EQUAL 4)
    message(FATAL_ERROR "The 469e Windows engine is 32-bit: configure with -A Win32 (or the x86 clang-cl toolchain file)")
  endif()
  target_sources(NabCompat PRIVATE GamepadWin.cpp)
  target_compile_definitions(NabCompat PRIVATE ${NAB_DEFS} WIN32 _WINDOWS WINDOWS_IGNORE_PACKING_MISMATCH=1
                             "NABCOMPAT_API=__declspec(dllexport)")
  # static CRT (/MT), like 469e's own DLLs: the module needs no Visual C++ redistributable on the player's PC
  set_property(TARGET NabCompat PROPERTY MSVC_RUNTIME_LIBRARY MultiThreaded)
  target_compile_options(NabCompat PRIVATE /Zc:wchar_t- /Zp4 /arch:SSE2 /GR- /EHsc /W3)
  if(CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
    # clang's __m128 already has operators; UnX86.h only defines its own for real MSVC unless this guard is set
    target_compile_definitions(NabCompat PRIVATE __XNAMATHVECTOR_INL__=1)
    target_compile_options(NabCompat PRIVATE -Wno-everything "/clang:-ffile-prefix-map=${_nab_root}/=")
  endif()
  target_link_options(NabCompat PRIVATE /LARGEADDRESSAWARE)
  # what the library is (version information, packaging/setup/gen-win-rc.py; virus scanners distrust a library that does not say)
  set(NAB_WIN_RES "" CACHE FILEPATH "a compiled .res with the library's version information")
  if(NAB_WIN_RES)
    target_link_options(NabCompat PRIVATE /release "${NAB_WIN_RES}")
  endif()
  target_link_libraries(NabCompat PRIVATE ${OLDUNREAL_SDK}/Core/Lib/Core.lib dinput8 user32 ole32)
  target_include_directories(NabCompat PRIVATE ${NAB_SDK_INC}/Core/Inc)
else()
  find_package(SDL2 REQUIRED)    # sdl2-config / SDL2Config.cmake; for cross builds point CMAKE_FIND_ROOT_PATH at the sysroot
  if(NOT OLDUNREAL_SYSTEM_DIR)
    message(FATAL_ERROR "Set OLDUNREAL_SYSTEM_DIR to the engine System64/SystemARM64 directory containing Core.so")
  endif()
  if(CMAKE_SYSTEM_PROCESSOR MATCHES "aarch64|arm64|ARM64")
    set(NAB_ARCH_DEFS __LINUX_ARM__=1 "ENGINE_ARCHITECTURE=\"arm64\"")
  else()
    set(NAB_ARCH_DEFS __LINUX_X86__=1 "ENGINE_ARCHITECTURE=\"amd64\"")
    target_compile_options(NabCompat PRIVATE -msse -msse2)
  endif()
  target_sources(NabCompat PRIVATE GamepadSDL.cpp)
  target_compile_definitions(NabCompat PRIVATE ${NAB_DEFS} _REENTRANT=1 ${NAB_ARCH_DEFS})
  target_compile_options(NabCompat PRIVATE "-ffile-prefix-map=${_nab_root}/=" -fsigned-char -fno-strict-aliasing -Wno-inline-new-delete)
  target_link_options(NabCompat PRIVATE -Wl,--no-undefined "-Wl,-rpath,$ORIGIN")
  target_link_libraries(NabCompat PRIVATE ${OLDUNREAL_SYSTEM_DIR}/Core.so ${SDL2_LIBRARIES})
  target_include_directories(NabCompat PRIVATE ${SDL2_INCLUDE_DIRS})
endif()
