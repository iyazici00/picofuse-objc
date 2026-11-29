set(NAME "picofuse-objc-graphics")

# Each device is a file of its own, so a program only links those it uses, and
# their drivers
add_library(${NAME} STATIC
    NXGraphicsContext.m
    NXDisplay.m
    SDLDisplay.m
    SDLInput.m
    DRMDisplay.m
    PimoroniDisplayPack.m
    PimoroniInkyPack.m
)
target_include_directories(${NAME} PUBLIC ${PROJECT_SOURCE_DIR}/include)
target_include_directories(${NAME} PRIVATE ${PROJECT_SOURCE_DIR}/src/Foundation)
target_link_libraries(${NAME} PUBLIC picofuse-objc-application PkgConfig::PICOFUSE_DEV)

# Install alongside picofuse, for the same board or host
picofuse_objc_install(${NAME}
    DESCRIPTION "Objective-C Graphics framework"
    REQUIRES picofuse-objc-application picofuse-dev picofuse-pix
    HEADERS Graphics
)
