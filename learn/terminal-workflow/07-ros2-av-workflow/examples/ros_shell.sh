# Source from ~/.bashrc. ⚠️ Not executed in the course sandbox (needs ROS 2).
# Adjust ROS_DISTRO (humble = Ubuntu 22.04, jazzy = 24.04). Autoware/ AlpaSim docs say which one they need.
export ROS_DISTRO=${ROS_DISTRO:-humble}
[ -f /opt/ros/$ROS_DISTRO/setup.bash ] && source /opt/ros/$ROS_DISTRO/setup.bash
alias sw='source install/setup.bash'                          # "source workspace" after a build
alias cb='colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_EXPORT_COMPILE_COMMANDS=ON'
alias cbp='colcon build --symlink-install --packages-up-to'   # cbp my_pkg
alias ct='colcon test --packages-select'                      # ct my_pkg ; then: colcon test-result --verbose
alias rtl='ros2 topic list'
alias rnl='ros2 node list'
# Pick the right DDS domain per person/machine so teammates' robots don't see each other:
export ROS_DOMAIN_ID=${ROS_DOMAIN_ID:-42}
