#!/bin/bash

# ROS 2 Workspace Setup Script for Physical AI & Humanoid Robotics Curriculum
# This script automates the setup of ROS 2 workspaces for the curriculum modules

set -e  # Exit immediately if a command exits with a non-zero status

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}Setting up ROS 2 workspaces for Physical AI & Humanoid Robotics Curriculum${NC}"

# Check if ROS 2 Humble is sourced
if [ -z "$ROS_DISTRO" ] || [ "$ROS_DISTRO" != "humble" ]; then
    echo -e "${RED}Error: ROS 2 Humble is not sourced. Please source your ROS 2 installation first.${NC}"
    echo "Run: source /opt/ros/humble/setup.bash"
    exit 1
fi

echo -e "${YELLOW}ROS 2 Humble detected. Proceeding with workspace setup...${NC}"

# Define workspace paths
WORKSPACES_ROOT="ros-workspaces"
MODULE_1_WS="$WORKSPACES_ROOT/module_1_basics_ws"
MODULE_2_WS="$WORKSPACES_ROOT/module_2_simulation_ws"
MODULE_3_WS="$WORKSPACES_ROOT/module_3_ai_ws"
MODULE_4_WS="$WORKSPACES_ROOT/module_4_vla_ws"
COMMON_MSGS_WS="$WORKSPACES_ROOT/common_msgs"

# Function to create a basic ROS package
create_basic_package() {
    local ws_path=$1
    local pkg_name=$2
    local pkg_description=$3
    local build_type=${4:-"ament_python"}  # Default to ament_python
    
    echo "Creating package $pkg_name in $ws_path"
    
    # Create the package
    cd "$ws_path/src"
    ros2 pkg create --build-type $build_type --description "$pkg_description" --license "Apache-2.0" --maintainer-email "curriculum@physical-ai.org" --maintainer-name "Physical AI Curriculum Team" $pkg_name
    
    # If using ament_python, we need to set up the proper Python package structure
    if [ "$build_type" = "ament_python" ]; then
        local pkg_path="$ws_path/src/$pkg_name"
        mkdir -p "$pkg_path/$pkg_name"
        touch "$pkg_path/$pkg_name/__init__.py"
        echo -e "from setuptools import find_packages, setup\n\npackage_name = '$pkg_name'\n\nsetup(\n    name=package_name,\n    version='0.0.0',\n    packages=find_packages(exclude=['test']),\n    data_files=[\n        ('share/ament_index/resource_index/packages',\n            ['resource/' + package_name]),\n        ('share/' + package_name, ['package.xml']),\n    ],\n    install_requires=['setuptools'],\n    zip_safe=True,\n    maintainer='Physical AI Curriculum Team',\n    maintainer_email='curriculum@physical-ai.org',\n    description='$pkg_description',\n    license='Apache-2.0',\n    tests_require=['pytest'],\n    entry_points={\n        'console_scripts': [\n        ],\n    },\n)" > "$pkg_path/setup.py"
        echo -e "[develop]\nscript-dir=$ws_path/install/lib/$pkg_name\n[install]\ninstall-scripts=$ws_path/install/lib/$pkg_name\n" > "$pkg_path/setup.cfg"
    fi
}

# Create src directory if it doesn't exist
mkdir -p "$MODULE_1_WS/src"
mkdir -p "$MODULE_2_WS/src"
mkdir -p "$MODULE_3_WS/src"
mkdir -p "$MODULE_4_WS/src"
mkdir -p "$COMMON_MSGS_WS/src"

echo -e "${GREEN}Creating basic ROS packages for each module...${NC}"

# Create common messages package
create_basic_package "$COMMON_MSGS_WS" "common_msgs" "Common message types for the Physical AI curriculum" "ament_cmake"

# Create packages for Module 1 (ROS 2 Basics)
create_basic_package "$MODULE_1_WS" "robot_nervous_system_examples" "ROS 2 basics examples for the Physical AI curriculum" "ament_python"

# Create packages for Module 2 (Digital Twin)
create_basic_package "$MODULE_2_WS" "digital_twin_examples" "Gazebo and Unity simulation examples for the Physical AI curriculum" "ament_python"

# Create packages for Module 3 (AI Brain)
create_basic_package "$MODULE_3_WS" "ai_brain_examples" "AI perception and navigation examples for the Physical AI curriculum" "ament_python"

# Create packages for Module 4 (VLA)
create_basic_package "$MODULE_4_WS" "vla_examples" "Vision-Language-Action examples for the Physical AI curriculum" "ament_python"

echo -e "${GREEN}Installing ROS dependencies...${NC}"
cd "$MODULE_1_WS"
rosdep install --from-paths src --ignore-src -r -y || echo "Some dependencies may need to be installed manually"

cd "$MODULE_2_WS"
rosdep install --from-paths src --ignore-src -r -y || echo "Some dependencies may need to be installed manually"

cd "$MODULE_3_WS"
rosdep install --from-paths src --ignore-src -r -y || echo "Some dependencies may need to be installed manually"

cd "$MODULE_4_WS"
rosdep install --from-paths src --ignore-src -r -y || echo "Some dependencies may need to be installed manually"

echo -e "${GREEN}Building workspaces...${NC}"

# Build each workspace
cd "$MODULE_1_WS"
colcon build --packages-select robot_nervous_system_examples

cd "$MODULE_2_WS"
colcon build --packages-select digital_twin_examples

cd "$MODULE_3_WS"
colcon build --packages-select ai_brain_examples

cd "$MODULE_4_WS"
colcon build --packages-select vla_examples

# Build common messages
cd "$COMMON_MSGS_WS"
colcon build --packages-select common_msgs

echo -e "${GREEN}ROS 2 workspaces setup complete!${NC}"
echo -e "${YELLOW}To use the workspaces, source them in your bashrc or run:${NC}"
echo "source $MODULE_1_WS/install/setup.bash"
echo "source $MODULE_2_WS/install/setup.bash"
echo "source $MODULE_3_WS/install/setup.bash"
echo "source $MODULE_4_WS/install/setup.bash"
echo "source $COMMON_MSGS_WS/install/setup.bash"