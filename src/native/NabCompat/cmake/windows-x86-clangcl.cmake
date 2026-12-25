# clang-cl cross toolchain for the 32-bit Windows engine (MSVC C++ ABI, which the engine's DLLs require: mingw-w64 cannot
# build this module). The MSVC CRT/STL and Windows SDK come from xwin (https://github.com/Jake-Shadle/xwin):
#   xwin --accept-license splat --output $HOME/.xwin        (accepting Microsoft's license is the player's decision)
#   cmake -S src/native/NabCompat -B build/cmake-win32 -G Ninja -DCMAKE_TOOLCHAIN_FILE=cmake/windows-x86-clangcl.cmake \
#         -DXWIN_DIR=$HOME/.xwin
set(CMAKE_SYSTEM_NAME Windows)
set(CMAKE_SYSTEM_PROCESSOR x86)
set(XWIN_DIR "$ENV{XWIN_DIR}" CACHE PATH "xwin splat directory")
set(CMAKE_C_COMPILER clang-cl)
set(CMAKE_CXX_COMPILER clang-cl)
set(CMAKE_C_COMPILER_TARGET i686-pc-windows-msvc)
set(CMAKE_CXX_COMPILER_TARGET i686-pc-windows-msvc)
# The repository root: the nearest folder above this one that holds the shared tools/uepkg.py (... here, src/... in the
# flat NAB-RePumped-Release layout).
set(_nab_root "${CMAKE_CURRENT_LIST_DIR}")
foreach(_i RANGE 8)
  if(EXISTS "${_nab_root}/tools/uepkg.py")
    break()
  endif()
  get_filename_component(_nab_root "${_nab_root}/.." ABSOLUTE)
endforeach()
find_program(NAB_LLD_LINK lld-link HINTS "${_nab_root}/build/tools/lld")
set(CMAKE_LINKER "${NAB_LLD_LINK}")
# any installed LLVM (newest first): Debian/Ubuntu keep the unversioned tools in /usr/lib/llvm-<N>/bin
file(GLOB _nab_llvm_bins LIST_DIRECTORIES true /usr/lib/llvm-*/bin)
list(SORT _nab_llvm_bins COMPARE NATURAL ORDER DESCENDING)
find_program(CMAKE_AR NAMES llvm-lib HINTS ${_nab_llvm_bins})
find_program(CMAKE_RC_COMPILER NAMES llvm-rc HINTS ${_nab_llvm_bins})
find_program(CMAKE_MT NAMES llvm-mt HINTS ${_nab_llvm_bins})
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
set(_inc "/imsvc ${XWIN_DIR}/crt/include /imsvc ${XWIN_DIR}/sdk/include/ucrt /imsvc ${XWIN_DIR}/sdk/include/um /imsvc ${XWIN_DIR}/sdk/include/shared")
# _ALLOW_COMPILER_AND_STL_VERSION_MISMATCH: the xwin MSVC STL wants clang 19 or newer; with clang 18 (Ubuntu 24.04) it stops at
# yvals_core.h. (_CL_ cannot carry it here: clang-cl appends _CL_ after CMake's "--", as a file name.)
set(_def "/D_ALLOW_COMPILER_AND_STL_VERSION_MISMATCH")
set(CMAKE_C_FLAGS_INIT "${_inc} ${_def}")
set(CMAKE_CXX_FLAGS_INIT "${_inc} ${_def}")
set(_lib "/libpath:${XWIN_DIR}/crt/lib/x86 /libpath:${XWIN_DIR}/sdk/lib/ucrt/x86 /libpath:${XWIN_DIR}/sdk/lib/um/x86")
set(CMAKE_EXE_LINKER_FLAGS_INIT "${_lib}")
set(CMAKE_SHARED_LINKER_FLAGS_INIT "${_lib}")
set(CMAKE_MODULE_LINKER_FLAGS_INIT "${_lib}")
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded")   # static CRT, like 469e's own DLLs: no VC++ redistributable needed
