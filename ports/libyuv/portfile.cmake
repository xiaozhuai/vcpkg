vcpkg_from_git(
    OUT_SOURCE_PATH SOURCE_PATH
    URL https://chromium.googlesource.com/libyuv/libyuv
    REF 8aca34a98df00659add505a4997f83c8475a19fb
    # Check https://chromium.googlesource.com/libyuv/libyuv/+/refs/heads/main/include/libyuv/version.h for a version!
    PATCHES
        cmake.patch
        fix-android-sme.patch
)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/libyuv-config.cmake.in" DESTINATION "${SOURCE_PATH}")

set(BUILD_OPTIONS)
vcpkg_cmake_get_vars(cmake_vars_file)
include("${cmake_vars_file}")
if(VCPKG_DETECTED_CMAKE_CXX_COMPILER_ID STREQUAL "MSVC" AND NOT VCPKG_TARGET_IS_UWP)
    # Use Clang's SIMD kernels with the MSVC ABI.
    # https://github.com/microsoft/vcpkg/pull/10398
    set(VCPKG_POLICY_SKIP_ARCHITECTURE_CHECK enabled)

    vcpkg_find_acquire_program(CLANG)
    get_filename_component(clang_dir "${CLANG}" DIRECTORY)
    set(clang_cl "${clang_dir}/clang-cl.exe")
    if(NOT EXISTS "${clang_cl}")
        message(FATAL_ERROR "libyuv requires clang-cl.exe, but it was not found next to ${CLANG}.")
    endif()

    if(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm")
        set(clang_target "arm")
    elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm64")
        set(clang_target "aarch64")
    elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "x86")
        set(clang_target "i686")
    elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "x64")
        set(clang_target "x86_64")
    else()
        message(FATAL_ERROR "Unsupported clang-cl target architecture: ${VCPKG_TARGET_ARCHITECTURE}")
    endif()

    set(clang_target "${clang_target}-pc-windows-msvc")
    message(STATUS "Building libyuv with ${clang_cl} for ${clang_target}")
    string(APPEND VCPKG_C_FLAGS " --target=${clang_target}")
    string(APPEND VCPKG_CXX_FLAGS " --target=${clang_target}")

    set(BUILD_OPTIONS
        "-DCMAKE_C_COMPILER:FILEPATH=${clang_cl}"
        "-DCMAKE_CXX_COMPILER:FILEPATH=${clang_cl}"
    )
endif()

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        tools BUILD_TOOLS
    INVERTED_FEATURES
        jpeg LIBYUV_DISABLE_JPEG
)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${FEATURE_OPTIONS}
        ${BUILD_OPTIONS}
    OPTIONS_DEBUG
        -DBUILD_TOOLS=OFF
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup()
if("tools" IN_LIST FEATURES)
    vcpkg_copy_tools(TOOL_NAMES yuvconvert yuvconstants AUTO_CLEAN)
endif()

if(VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/libyuv/basic_types.h" "defined(LIBYUV_USING_SHARED_LIBRARY)" "1")
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

file(COPY "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
