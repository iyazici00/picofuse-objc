set(NAME "picofuse-objc-network")

# The Wi-Fi radio, and the networks it finds and joins
add_library(${NAME} STATIC
    NXWirelessNetwork.m
    NXNetworkEvent.m
    NXNetworkInterface.m
    NXNetworkTime.m
    NXNetworkResolver.m
)
target_include_directories(${NAME} PUBLIC ${PROJECT_SOURCE_DIR}/include)
target_include_directories(${NAME} PRIVATE ${PROJECT_SOURCE_DIR}/src/Foundation)
target_link_libraries(${NAME} PUBLIC picofuse-objc-application PkgConfig::PICOFUSE_NET)

# Install alongside picofuse, for the same board or host
picofuse_objc_install(${NAME}
    DESCRIPTION "Objective-C Network framework"
    REQUIRES picofuse-objc-application picofuse-net
    HEADERS Network
)
