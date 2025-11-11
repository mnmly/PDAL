#
# E57 Plugin Framework Bundling for macOS
#
# This script bundles XercesC dependency into the PDAL framework
# and fixes install names for proper runtime loading
#

if (NOT (APPLE AND PDAL_LIB_TYPE STREQUAL "SHARED"))
    return()
endif()

# Fix rpath for E57 plugins to find xerces-c in framework
# @loader_path/../.. points to framework/Versions/A where pdalcpp is
# @loader_path/../../Libraries points to framework/Versions/A/Libraries where xerces-c is
set_target_properties(${e57plugin_reader} PROPERTIES
    INSTALL_RPATH "@loader_path/../..;@loader_path/../../Libraries"
    BUILD_WITH_INSTALL_RPATH FALSE
)
set_target_properties(${e57plugin_writer} PROPERTIES
    INSTALL_RPATH "@loader_path/../..;@loader_path/../../Libraries"
    BUILD_WITH_INSTALL_RPATH FALSE
)

# Install script to bundle XercesC into framework
install(CODE "
    # Get the XercesC library path
    set(XERCESC_LIB \"${XercesC_LIBRARY_RELEASE}\")
    if(NOT XERCESC_LIB)
        set(XERCESC_LIB \"${XercesC_LIBRARIES}\")
    endif()
    get_filename_component(XERCESC_LIB_DIR \"\${XERCESC_LIB}\" DIRECTORY)
    file(GLOB XERCESC_DYLIBS \"\${XERCESC_LIB_DIR}/libxerces-c*.dylib\")

    # Determine framework path
    if(\"\${CMAKE_INSTALL_PREFIX}\" MATCHES \".*Frameworks$\")
        set(FRAMEWORK_DIR \"\${CMAKE_INSTALL_PREFIX}/${PDAL_LIB_NAME}.framework/Versions/A\")
    else()
        set(FRAMEWORK_DIR \"\${CMAKE_INSTALL_PREFIX}/Library/Frameworks/${PDAL_LIB_NAME}.framework/Versions/A\")
    endif()

    # Create Libraries directory if it doesn't exist
    file(MAKE_DIRECTORY \"\${FRAMEWORK_DIR}/Libraries\")

    # Create symlink from framework root to Libraries
    get_filename_component(FRAMEWORK_ROOT \"\${FRAMEWORK_DIR}/../..\" ABSOLUTE)
    if(NOT EXISTS \"\${FRAMEWORK_ROOT}/Libraries\")
        execute_process(
            COMMAND \${CMAKE_COMMAND} -E create_symlink Versions/Current/Libraries \"\${FRAMEWORK_ROOT}/Libraries\"
        )
    endif()

    # Copy XercesC libraries to framework Libraries directory
    foreach(XERCESC_LIB \${XERCESC_DYLIBS})
        get_filename_component(XERCESC_NAME \"\${XERCESC_LIB}\" NAME)
        message(STATUS \"Bundling \${XERCESC_NAME} into framework\")

        # Resolve symlinks and copy the actual file
        get_filename_component(XERCESC_REAL \"\${XERCESC_LIB}\" REALPATH)
        file(COPY \"\${XERCESC_REAL}\" DESTINATION \"\${FRAMEWORK_DIR}/Libraries\")
        get_filename_component(XERCESC_REAL_NAME \"\${XERCESC_REAL}\" NAME)

        # Create symlink if original was a symlink
        if(NOT \"\${XERCESC_NAME}\" STREQUAL \"\${XERCESC_REAL_NAME}\")
            execute_process(
                COMMAND \${CMAKE_COMMAND} -E create_symlink \"\${XERCESC_REAL_NAME}\" \"\${FRAMEWORK_DIR}/Libraries/\${XERCESC_NAME}\"
            )
        endif()

        # Fix install name of the bundled library
        execute_process(
            COMMAND install_name_tool -id \"@rpath/\${XERCESC_REAL_NAME}\" \"\${FRAMEWORK_DIR}/Libraries/\${XERCESC_REAL_NAME}\"
        )
    endforeach()

    # Fix E57 plugins to use @rpath for xerces-c
    file(GLOB E57_PLUGINS \"\${FRAMEWORK_DIR}/PlugIns/*e57*.dylib\")
    foreach(E57_PLUGIN \${E57_PLUGINS})
        message(STATUS \"Fixing dependencies for \${E57_PLUGIN}\")
        # Get original xerces paths from the plugin
        execute_process(
            COMMAND otool -L \"\${E57_PLUGIN}\"
            OUTPUT_VARIABLE OTOOL_OUTPUT
        )

        # Fix each xerces-c reference to use @rpath without Libraries prefix
        # The rpath already includes @loader_path/../../Libraries
        string(REGEX MATCHALL \"/[^\\n]*libxerces-c[^\\n]*\\.dylib\" XERCESC_REFS \"\${OTOOL_OUTPUT}\")
        foreach(XERCESC_REF \${XERCESC_REFS})
            string(STRIP \"\${XERCESC_REF}\" XERCESC_REF)
            get_filename_component(XERCESC_BASENAME \"\${XERCESC_REF}\" NAME)
            message(STATUS \"  Changing \${XERCESC_REF} -> @rpath/\${XERCESC_BASENAME}\")
            execute_process(
                COMMAND install_name_tool -change \"\${XERCESC_REF}\" \"@rpath/\${XERCESC_BASENAME}\" \"\${E57_PLUGIN}\"
            )
        endforeach()
    endforeach()
")
