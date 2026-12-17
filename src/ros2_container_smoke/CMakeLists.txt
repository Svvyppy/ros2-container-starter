cmake_minimum_required(VERSION 3.16)
project(ros2_container_smoke LANGUAGES CXX)

find_package(ament_cmake REQUIRED)
find_package(rclcpp REQUIRED)

add_executable(container_smoke src/container_smoke.cpp)
target_compile_features(container_smoke PRIVATE cxx_std_17)
target_link_libraries(container_smoke PRIVATE rclcpp::rclcpp)

install(TARGETS container_smoke DESTINATION lib/${PROJECT_NAME})

ament_package()
