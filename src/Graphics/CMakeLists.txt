set(NAME "picofuse-objc-graphics")

# What every display shares, and drawing: the displays themselves are in Devices
add_library(${NAME} STATIC
    NXGraphicsContext.m
    NXDisplay.m
)
target_include_directories(${NAME} PUBLIC ${PROJECT_SOURCE_DIR}/include)
target_include_directories(${NAME} PRIVATE ${PROJECT_SOURCE_DIR}/src/Foundation)
target_link_libraries(${NAME} PUBLIC picofuse-objc-application PkgConfig::PICOFUSE_PIX)

# Install alongside picofuse, for the same board or host
picofuse_objc_install(${NAME}
    DESCRIPTION "Objective-C Graphics framework"
    REQUIRES picofuse-objc-application picofuse-pix
    HEADERS Graphics
)
