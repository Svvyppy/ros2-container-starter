#include <rclcpp/rclcpp.hpp>

int main(int argc, char** argv) {
  rclcpp::init(argc, argv);
  {
    rclcpp::Node node("container_smoke");
    RCLCPP_INFO(node.get_logger(), "ROS 2 Jazzy runtime is ready");
  }
  rclcpp::shutdown();
  return 0;
}
