# RoboND-GoChaseIt

Implementation of the "Go Chase It!" project from Udacity's Robotics Software Engineer Nanodegree program. This project demonstrates ROS package development, robot URDF configuration, world simulation, and image processing-based autonomous behavior in Gazebo.

## Project Overview

The "Go Chase It!" project showcases:
- **Custom Robot Design**: A differential-drive robot with camera and laser sensors defined in URDF format
- **World Simulation**: A complete Gazebo world environment with interactive models
- **ROS Packages**: Two coordinated ROS packages (`my_robot` and `ball_chaser`) that enable autonomous ball-tracking behavior
- **Image Processing**: Real-time color-based ball detection and tracking
- **Motor Control**: ROS service-based robot movement commands

## Project Structure

```
RoboND-GoChaseIt/
├── my_robot/                 # Robot model and world packages
│   ├── launch/              # Gazebo and RViz launch configurations
│   ├── meshes/              # 3D mesh assets (Hokuyo sensor)
│   ├── urdf/                # Robot URDF and Gazebo configuration
│   ├── worlds/              # Gazebo world files
│   ├── rviz/                # RViz configuration
│   ├── CMakeLists.txt
│   └── package.xml
│
├── ball_chaser/             # Ball detection and control packages
│   ├── launch/              # ROS launch files
│   ├── src/                 # C++ implementation
│   │   ├── process_image.cpp   # Ball detection node
│   │   └── drive_bot.cpp       # Motor control service
│   ├── srv/                 # Custom ROS service definition
│   ├── CMakeLists.txt
│   └── package.xml
│
├── LICENSE                  # License information (see NOTICE for details)
├── LICENSE.CC-BY-3.0        # Creative Commons Attribution 3.0 (OSRF/Gazebo assets)
├── NOTICE                   # Detailed licensing and attribution
└── README.md               # This file
```

## System Requirements

| Component | Requirement |
|-----------|-------------|
| **Operating System** | Linux (Ubuntu 18.04 LTS or later) |
| **ROS Distribution** | ROS Melodic, Noetic, or equivalent |
| **Gazebo Version** | 9.x or later |
| **C++ Compiler** | GCC/G++ with C++11 support |
| **CMake** | 3.0.2 or later |
| **RAM** | Minimum 2 GB (4 GB recommended) |

## Dependencies

### System Dependencies
```bash
sudo apt-get update
sudo apt-get install ros-<distro>-gazebo-ros-pkgs ros-<distro>-gazebo-ros-control
sudo apt-get install ros-<distro>-ros-controllers ros-<distro>-joint-state-publisher
```

Replace `<distro>` with your ROS distribution (e.g., `melodic`, `noetic`).

### ROS Dependencies
- `roscpp` - ROS C++ client library
- `rospy` - ROS Python client library
- `gazebo_ros` - Gazebo ROS integration
- `std_srvs` - Standard ROS services
- `image_transport` - Image publishing/subscribing
- `cv_bridge` - OpenCV and ROS bridge

## Building the Project

### 1. Create/Navigate to Catkin Workspace
```bash
mkdir -p ~/catkin_ws/src
cd ~/catkin_ws/src
```

### 2. Clone this Repository
```bash
git clone <this-repo-url>
cd ~/catkin_ws
```

Note: This repository contains two catkin packages at the repo root (my_robot and ball_chaser). Clone it directly into catkin_ws/src without adding extra nesting.

For the public-safe version, the solution sources are not included. Run the
helper script to patch the skeleton files in place:
```bash
./scripts/apply_solution.sh
```

To revert back to the original (ND-compliant) skeleton files:
```bash
./scripts/reset_to_skeleton.sh
```

### 3. Install Dependencies
```bash
rosdep install --from-paths src --ignore-src -r -y
```

### 4. Build with Catkin
```bash
catkin_make
```

### 5. Source Setup Script
```bash
source devel/setup.bash
```

## Running the Simulation

### Launch the Complete Simulation
```bash
roslaunch my_robot world.launch
```

This command:
- Starts the Gazebo simulator with the world environment
- Spawns the robot at the origin
- Launches RViz for visualization
- Loads all robot descriptions and plugins

### Run the Ball Chaser (in another terminal)
```bash
source devel/setup.bash
roslaunch ball_chaser ball_chaser.launch
```

This command:
- Starts the image processing node (`process_image`)
- Starts the motor control service (`drive_bot`)
- Connects the nodes to enable autonomous ball tracking

### Manual Robot Control (optional)
To move the robot manually for testing:
```bash
rostopic pub /cmd_vel geometry_msgs/Twist "linear: {x: 0.5, y: 0.0, z: 0.0}" "angular: {x: 0.0, y: 0.0, z: 0.0}"
```

## Project Components

### my_robot Package
- **Robot Description (URDF)**: Defines the robot's structure, sensors, and physical properties
- **Gazebo Configuration**: Plugin and physics configurations for simulation
- **World Files**: Complete environment with models and scene setup
- **Launch Files**: Orchestrates the complete simulation startup

### ball_chaser Package
- **process_image.cpp**: 
  - Subscribes to camera feed
  - Detects white ball using color thresholding
  - Publishes movement commands based on ball position
  
- **drive_bot.cpp**:
  - Implements ROS service for wheel velocity commands
  - Handles robot movement requests
  - Provides feedback on command execution

- **DriveToTarget.srv**: Custom service definition for movement commands

## How It Works

1. The robot spawns in the Gazebo world with a mounted camera and laser scanner
2. The camera feed is processed by the `process_image` node to detect a white ball
3. When a ball is detected:
   - The node calculates the ball's position in the image
   - Generates movement commands (forward, backward, turn left/right)
   - Sends commands via the `drive_bot` service
4. The robot responds by moving toward the detected ball
5. Simulation continues until the ball is lost or the simulation is stopped

## Licensing and Attribution

This repository contains course-adapted materials from Udacity's Robotics Software Engineer Nanodegree program, along with imported third-party assets.

**Important**: This repository is provided with mixed provenance:
- Files adapted from Udacity course materials and tutorials
- Imported assets from OSRF/Gazebo model repository
- Learner-authored project implementations

See [NOTICE](NOTICE) and license files for detailed attribution:
- [LICENSE](LICENSE) - Overview of all licenses
- [LICENSE.CC-BY-3.0](LICENSE.CC-BY-3.0) - Creative Commons Attribution (OSRF/Gazebo assets)

Udacity course materials are governed by Udacity's Terms of Use. Educational Content is licensed under CC BY-NC-ND 4.0 only when explicitly marked by Udacity. Otherwise, all rights are reserved by Udacity. See https://www.udacity.com/legal/terms-of-use for details.

Users should respect these attributions and understand that no claim is made for wholly original authorship of course-adapted materials.

## Troubleshooting

### Issue: Gazebo doesn't start
**Solution**: Ensure Gazebo is properly installed and compatible with your ROS version
```bash
gazebo --version
```

### Issue: ROS nodes don't communicate
**Solution**: Verify ROS master is running and all terminals have sourced `devel/setup.bash`
```bash
rosnode list
```

### Issue: Camera doesn't detect ball
**Solution**: Ensure the ball is clearly visible and white; adjust color thresholding in `process_image.cpp` if needed

### Issue: Build errors related to OpenCV
**Solution**: Install OpenCV development packages
```bash
sudo apt-get install libopencv-dev python3-opencv
```

## Learning Resources

- [ROS Official Documentation](http://wiki.ros.org/)
- [Gazebo Tutorials](http://gazebosim.org/tutorials)
- [URDF Documentation](http://wiki.ros.org/urdf)
- [Udacity Robotics Nanodegree](https://www.udacity.com/course/robotics-software-engineer--nd209)

## Acknowledgments

This project was completed as part of Udacity's Robotics Software Engineer Nanodegree program. The project structure, specifications, and learning objectives are from Udacity's curriculum.

Robot model assets and simulation components are derived from:
- ROS community resources and tutorials
- Gazebo simulation models (OSRF)
- Open-source robotics examples

## License Summary

See [NOTICE](NOTICE), [LICENSE](LICENSE), and associated license files for complete information.

**Short version**: This repo contains course-adapted materials (Udacity copyright with educational use permitted) and imported OSRF/Gazebo assets (CC-BY-3.0). Learner implementations are provided as educational examples. See license files for complete terms.
