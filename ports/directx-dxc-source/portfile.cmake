set(VCPKG_POLICY_DLLS_IN_STATIC_LIBRARY enabled)

# Stay up to date with directx-dxc-tblgen
# dawn requires specific version of directx-dxc, when update this port, please check dawn's requirements
vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO microsoft/DirectXShaderCompiler
    REF 4488d1caffcd10dc9400378a2552317b00122632
    SHA512 3b75c88334b016429b319b593d374a3f2d43f469cef2cfddd831bc9720d7b845638c5104461615b45d0444cbd80cb66130a106bc80181d9aa3cc68aabd1cf7e6
    HEAD_REF main
    PATCHES
        001-fix-linkage.patch
        # Update this patch file when update version
        002-fix-gen-version-inc.patch
        003-fix-python.patch
        004-fix-cross-compilation.patch
)

function(z_vcpkg_from_github_to_path)
    cmake_parse_arguments(PARSE_ARGV 0 arg "" "OUT_SOURCE_PATH;REPO;REF;SHA512;HEAD_REF" "PATCHES")
    if(EXISTS "${arg_OUT_SOURCE_PATH}")
        file(GLOB children LIST_DIRECTORIES true "${arg_OUT_SOURCE_PATH}/*")
        if(NOT "${children}" STREQUAL "")
            message(FATAL_ERROR "The path ${arg_OUT_SOURCE_PATH} already exists and is not empty.")
        else()
            file(REMOVE_RECURSE "${arg_OUT_SOURCE_PATH}")
        endif()
        unset(children)
    endif()
    vcpkg_from_github(
        OUT_SOURCE_PATH out_source_path
        REPO "${arg_REPO}"
        REF "${arg_REF}"
        SHA512 "${arg_SHA512}"
        HEAD_REF "${arg_HEAD_REF}"
        PATCHES ${arg_PATCHES}
    )
    file(RENAME "${out_source_path}" "${arg_OUT_SOURCE_PATH}")
    file(REMOVE_RECURSE "${out_source_path}")
endfunction()

if(NOT VCPKG_TARGET_IS_WINDOWS)
    z_vcpkg_from_github_to_path(
        OUT_SOURCE_PATH "${SOURCE_PATH}/external/DirectX-Headers"
        REPO microsoft/DirectX-Headers
        REF 61c7718954ec73dbdd43c723240fe1a0452a3724
        SHA512 a44907889336e44f529a09aa68b9ad3b2d79fd52bc1840bd99cc33a5fc32e256ddda96e41eebd8780d1928b44a049ee4c3bada2d5d29e0bfb9ba2d6a14500780
        HEAD_REF main
    )
    z_vcpkg_from_github_to_path(
        OUT_SOURCE_PATH "${SOURCE_PATH}/external/SPIRV-Headers"
        REPO KhronosGroup/SPIRV-Headers
        REF f6f78c717057ac7f5f3ea021f3f962aaf9d4da7e
        SHA512 7b6d15231e2bdcb1566d82d4ec13cb2fe3d58e2949d6590225024059d7460c7e53ea866fe79b7a606cefb3f61f87cf555e19a0ae8a28c45376cacbf5118cb53d
        HEAD_REF main
    )
    z_vcpkg_from_github_to_path(
        OUT_SOURCE_PATH "${SOURCE_PATH}/external/SPIRV-Tools"
        REPO KhronosGroup/SPIRV-Tools
        REF ce1291d6b94ff29a7421c8bb9a67c3c2bc224f79
        SHA512 cd3341210e3871bcfac8327b1c04aee893a1ac6db2a90b45db3d0c57f26bb3a8f6acfc1d1653a54adb5a9822e9d3e6d18819ec0cff68c78e1fa6ce4c802d0e7c
        HEAD_REF main
    )
endif()

vcpkg_find_acquire_program(PYTHON3)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DDXC_ENABLE_HOST_TOOLS=OFF
        "-DLLVM_TABLEGEN=${CURRENT_HOST_INSTALLED_DIR}/manual-tools/directx-dxc-tblgen/llvm-tblgen${VCPKG_HOST_EXECUTABLE_SUFFIX}"
        "-DCLANG_TABLEGEN=${CURRENT_HOST_INSTALLED_DIR}/manual-tools/directx-dxc-tblgen/clang-tblgen${VCPKG_HOST_EXECUTABLE_SUFFIX}"
        "-DPython3_EXECUTABLE=${PYTHON3}"
        -DHLSL_OPTIONAL_PROJS_IN_DEFAULT=OFF
        -DHLSL_ENABLE_ANALYZE=OFF
        -DHLSL_OFFICIAL_BUILD=OFF
        -DHLSL_ENABLE_FIXED_VER=OFF
        # Use checked-in sources without depending on the system clang-format version.
        -DHLSL_DISABLE_SOURCE_GENERATION=ON
        -DHLSL_BUILD_DXILCONV=OFF
        -DHLSL_INCLUDE_TESTS=OFF
        -DHLSL_ENABLE_DEBUG_ITERATORS=ON
        -DENABLE_SPIRV_CODEGEN=OFF
        -DSPIRV_BUILD_TESTS=OFF
        -DLLVM_BUILD_INSTRUMENTED_COVERAGE=OFF
        -DLLVM_BUILD_RUNTIME=ON
        -DLLVM_BUILD_EXAMPLES=OFF
        -DLLVM_BUILD_TESTS=OFF
        -DLLVM_INCLUDE_TESTS=OFF
        -DLLVM_INCLUDE_DOCS=OFF
        -DLLVM_INCLUDE_EXAMPLES=OFF
        -DLLVM_OPTIMIZED_TABLEGEN=OFF
        -DLLVM_APPEND_VC_REV=OFF
        -DLLVM_ENABLE_RTTI=ON
        -DLLVM_ENABLE_EH=ON
        -DLLVM_ENABLE_TERMINFO=OFF
        -DLLVM_TARGETS_TO_BUILD=None
        -DLLVM_DEFAULT_TARGET_TRIPLE=dxil-ms-dx
        -DCLANG_CL=OFF
        -DCLANG_ENABLE_STATIC_ANALYZER=OFF
        -DCLANG_ENABLE_ARCMT=OFF
        -DCLANG_BUILD_EXAMPLES=OFF
        -DCLANG_INCLUDE_TESTS=OFF
        -DLIBCLANG_BUILD_STATIC=ON
    MAYBE_UNUSED_VARIABLES
        CLANG_CL
)

vcpkg_cmake_build(TARGET "dxildll;dxcompiler;dxc;dxv")

set(BUILD_DBG_DIR "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-dbg")
set(BUILD_REL_DIR "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-rel")

if(NOT EXISTS "${BUILD_REL_DIR}")
    message(FATAL_ERROR "${BUILD_REL_DIR} is not exists")
endif()

file(INSTALL
    "${SOURCE_PATH}/include/dxc/dxcapi.h"
    "${SOURCE_PATH}/include/dxc/dxcerrors.h"
    "${SOURCE_PATH}/include/dxc/dxcisense.h"
    "${SOURCE_PATH}/include/dxc/dxcpix.h"
    DESTINATION "${CURRENT_PACKAGES_DIR}/include/dxc"
)
if(VCPKG_TARGET_IS_WINDOWS)
    set(Z_VCPKG_DXC_TARGET_IS_WINDOWS ON)

    if(EXISTS "${BUILD_DBG_DIR}")
        file(INSTALL
            "${BUILD_DBG_DIR}/bin/dxil.dll"
            "${BUILD_DBG_DIR}/bin/dxil.pdb"
            "${BUILD_DBG_DIR}/bin/dxcompiler.dll"
            "${BUILD_DBG_DIR}/bin/dxcompiler.pdb"
            DESTINATION "${CURRENT_PACKAGES_DIR}/debug/bin"
        )
        file(INSTALL
            "${BUILD_DBG_DIR}/lib/dxil.lib"
            "${BUILD_DBG_DIR}/lib/dxcompiler.lib"
            DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib"
        )
    endif()

    file(INSTALL
        "${BUILD_REL_DIR}/bin/dxil.dll"
        "${BUILD_REL_DIR}/bin/dxil.pdb"
        "${BUILD_REL_DIR}/bin/dxcompiler.dll"
        "${BUILD_REL_DIR}/bin/dxcompiler.pdb"
        DESTINATION "${CURRENT_PACKAGES_DIR}/bin"
    )
    file(INSTALL
        "${BUILD_REL_DIR}/lib/dxil.lib"
        "${BUILD_REL_DIR}/lib/dxcompiler.lib"
        DESTINATION "${CURRENT_PACKAGES_DIR}/lib"
    )

    file(INSTALL
        "${BUILD_REL_DIR}/bin/dxil.dll"
        "${BUILD_REL_DIR}/bin/dxcompiler.dll"
        "${BUILD_REL_DIR}/bin/dxc.exe"
        "${BUILD_REL_DIR}/bin/dxv.exe"
        DESTINATION "${CURRENT_PACKAGES_DIR}/tools/directx-dxc"
    )
else()
    set(Z_VCPKG_DXC_TARGET_IS_WINDOWS OFF)

    file(INSTALL
        "${SOURCE_PATH}/include/dxc/WinAdapter.h"
        DESTINATION "${CURRENT_PACKAGES_DIR}/include/dxc"
    )

    if(EXISTS "${BUILD_DBG_DIR}")
        file(INSTALL
            "${BUILD_DBG_DIR}/lib/libdxil.so"
            "${BUILD_DBG_DIR}/lib/libdxcompiler.so"
            DESTINATION "${CURRENT_PACKAGES_DIR}/debug/lib"
        )
    endif()

    file(INSTALL
        "${BUILD_REL_DIR}/lib/libdxil.so"
        "${BUILD_REL_DIR}/lib/libdxcompiler.so"
        DESTINATION "${CURRENT_PACKAGES_DIR}/lib"
    )

    file(INSTALL
        "${BUILD_REL_DIR}/bin/dxc"
        "${BUILD_REL_DIR}/bin/dxv"
        DESTINATION "${CURRENT_PACKAGES_DIR}/tools/directx-dxc"
        USE_SOURCE_PERMISSIONS
    )
endif()

configure_file("${CMAKE_CURRENT_LIST_DIR}/directx-dxc-config.cmake.in" "${CURRENT_PACKAGES_DIR}/share/directx-dxc/directx-dxc-config.cmake" @ONLY)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.TXT")
