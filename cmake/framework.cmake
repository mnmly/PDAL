#
# macOS Framework-specific configuration
#

if (NOT APPLE OR NOT PDAL_LIB_TYPE STREQUAL "SHARED")
    return()
endif()

# Add rpath to Libraries directory for framework builds
set_target_properties(${PDAL_LIB_NAME} PROPERTIES
    INSTALL_RPATH "@loader_path/Libraries"
    BUILD_WITH_INSTALL_RPATH FALSE
)

# Framework header installation
if (APPLE AND PDAL_LIB_TYPE STREQUAL "SHARED")
    # For framework builds, install headers inside the framework
    # Headers go to Versions/A/Headers and symlinked from framework root
    set(FRAMEWORK_HEADER_DIR "${CMAKE_INSTALL_PREFIX}/Library/Frameworks/${PDAL_LIB_NAME}.framework/Versions/A/Headers")

    install(DIRECTORY ${PDAL_INCLUDE_DIR}/pdal/
        DESTINATION "${FRAMEWORK_HEADER_DIR}/pdal"
        FILES_MATCHING PATTERN "*.hpp"
        PERMISSIONS
            GROUP_EXECUTE WORLD_EXECUTE OWNER_EXECUTE
            GROUP_READ WORLD_READ OWNER_READ
            OWNER_WRITE
    )

    install(DIRECTORY ${PDAL_KERNELS_DIR}/
        DESTINATION "${FRAMEWORK_HEADER_DIR}/pdal/kernels"
        FILES_MATCHING PATTERN "*.hpp"
        PERMISSIONS
            GROUP_EXECUTE WORLD_EXECUTE OWNER_EXECUTE
            GROUP_READ WORLD_READ OWNER_READ
            OWNER_WRITE
    )

    install(DIRECTORY ${PDAL_IO_DIR}/
        DESTINATION "${FRAMEWORK_HEADER_DIR}/pdal/io"
        FILES_MATCHING PATTERN "*.hpp"
        PERMISSIONS
            GROUP_EXECUTE WORLD_EXECUTE OWNER_EXECUTE
            GROUP_READ WORLD_READ OWNER_READ
            OWNER_WRITE
    )

    install(DIRECTORY ${PDAL_FILTERS_DIR}/
        DESTINATION "${FRAMEWORK_HEADER_DIR}/pdal/filters"
        FILES_MATCHING PATTERN "*.hpp"
        PERMISSIONS
            GROUP_EXECUTE WORLD_EXECUTE OWNER_EXECUTE
            GROUP_READ WORLD_READ OWNER_READ
            OWNER_WRITE
    )

    install(FILES ${DIMENSION_OUTFILE} ${pdal_features_hpp}
        DESTINATION "${FRAMEWORK_HEADER_DIR}/pdal"
        PERMISSIONS
            GROUP_EXECUTE WORLD_EXECUTE OWNER_EXECUTE
            GROUP_READ WORLD_READ OWNER_READ
            OWNER_WRITE
    )

    # Install module map for Swift/SPM compatibility
    set(FRAMEWORK_MODULES_DIR "${CMAKE_INSTALL_PREFIX}/Library/Frameworks/${PDAL_LIB_NAME}.framework/Versions/A/Modules")
    install(FILES ${PDAL_CMAKE_DIR}/module.modulemap
        DESTINATION "${FRAMEWORK_MODULES_DIR}"
        PERMISSIONS
            GROUP_READ WORLD_READ OWNER_READ
            OWNER_WRITE
    )

    # Create symlinks from framework root
    install(CODE "
        execute_process(COMMAND ${CMAKE_COMMAND} -E create_symlink
            Versions/Current/Headers
            \"\$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}/Library/Frameworks/${PDAL_LIB_NAME}.framework/Headers\")
        execute_process(COMMAND ${CMAKE_COMMAND} -E create_symlink
            Versions/Current/Modules
            \"\$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}/Library/Frameworks/${PDAL_LIB_NAME}.framework/Modules\")
    ")
endif()
