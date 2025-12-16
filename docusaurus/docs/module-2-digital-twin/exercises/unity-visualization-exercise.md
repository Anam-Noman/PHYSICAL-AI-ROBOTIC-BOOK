# Unity Visualization Exercise

## Objective

In this exercise, you will set up Unity for robotics visualization, import a robot model, create a scene that mirrors your Gazebo environment, and implement ROS connection for real-time visualization.

## Prerequisites

- Completed Week 1-2 of Module 1 (ROS 2 fundamentals)
- Completed Week 6-7 content of Module 2
- Unity 2022.3 LTS installed
- Unity Robotics Hub packages installed

## Tasks

### Task 1: Set Up Unity for Robotics

1. Install Unity Hub and Unity 2022.3 LTS from the Unity website if not already installed.

2. Create a new 3D project in Unity named "PhysicalAIVisualization".

3. Install the Unity Robotics packages:
   - In Unity, go to Window → Package Manager
   - Install "ROS-TCP-Connector" from the Package Manager
   - Install "Robotics Simulation Library" if available

4. Create the basic folder structure in your Unity project:
   - Assets/Scenes
   - Assets/Models
   - Assets/Scripts
   - Assets/Prefabs
   - Assets/Materials

### Task 2: Create a Basic Scene

1. In the Unity scene, create a basic environment:
   - Add a large plane for the ground
   - Create walls using cube primitives (position, scale, and rotate appropriately)
   - Add furniture (cubes and cylinders for tables and boxes)

2. Create a simple humanoid robot using primitives:
   - Create a capsule for the torso
   - Create spheres for the head and joints
   - Create capsules for the limbs
   - Organize the hierarchy with the torso as the parent

3. Add appropriate materials to differentiate parts of the robot and environment.

### Task 3: Add ROS Connection

1. Create a new C# script (`RobotController.cs`) in Assets/Scripts:

   ```csharp
   using System.Collections;
   using System.Collections.Generic;
   using UnityEngine;
   using Unity.Robotics.ROSTCPConnector;
   using RosMessageTypes.Geometry;
   
   public class RobotController : MonoBehaviour
   {
       ROSConnection ros;
       public string robotTopicName = "unity_robot_pose";
   
       // Robot parts references
       public Transform torso;
       public Transform head;
       public Transform leftUpperLeg;
       public Transform leftLowerLeg;
       public Transform rightUpperLeg;
       public Transform rightLowerLeg;
   
       // Variables to store the received position and rotation
       Vector3 receivedPosition = Vector3.zero;
       Quaternion receivedRotation = Quaternion.identity;
   
       // Start is called before the first frame update
       void Start()
       {
           // Get the ROS connection static instance
           ros = ROSConnection.GetOrCreateInstance();
           // Subscribe to the topic
           ros.Subscribe<Unity.RosMessageTypes.Geometry.PoseStampedMsg>(robotTopicName, ReceivePose);
       }
   
       // Callback function invoked when a message is received from ROS
       void ReceivePose(Unity.RosMessageTypes.Geometry.PoseStampedMsg pose)
       {
           // Convert ROS coordinates (right-handed) to Unity coordinates (left-handed)
           // Flip the x and z axes and negate the y axis
           receivedPosition = new Vector3(
               (float)pose.pose.position.y, 
               (float)pose.pose.position.z, 
               (float)pose.pose.position.x
           );
           
           receivedRotation = new Quaternion(
               -(float)pose.pose.orientation.y, 
               -(float)pose.pose.orientation.z, 
               -(float)pose.pose.orientation.x, 
               (float)pose.pose.orientation.w
           );
       }
   
       // Update is called once per frame
       void Update()
       {
           // Update the robot's position and rotation in Unity
           if (torso != null)
           {
               torso.position = receivedPosition;
               torso.rotation = receivedRotation;
           }
   
           // You can update other parts of the robot based on additional joint data
           // For now, just keep them relatively positioned
       }
   }
   ```

2. Attach this script to an empty GameObject in your scene named "RobotController".

3. Assign the robot parts to the corresponding fields in the Inspector.

### Task 4: Create a Robot Visualization Manager

1. Create another script (`VisualizationManager.cs`) in Assets/Scripts:

   ```csharp
   using System.Collections;
   using System.Collections.Generic;
   using UnityEngine;
   using Unity.Robotics.ROSTCPConnector;
   using RosMessageTypes.Sensor;
   
   public class VisualizationManager : MonoBehaviour
   {
       ROSConnection ros;
       public string laserTopicName = "unity_laser_scan";
       public GameObject laserVisualizationPrefab;
       public Transform laserOrigin;
   
       // Start is called before the first frame update
       void Start()
       {
           ros = ROSConnection.GetOrCreateInstance();
           ros.Subscribe<LaserScanMsg>(laserTopicName, ReceiveLaserScan);
       }
   
       // Callback to process incoming laser scan messages
       void ReceiveLaserScan(LaserScanMsg scan)
       {
           // Clear previous laser visualizations
           foreach (Transform child in laserOrigin)
           {
               Destroy(child.gameObject);
           }
   
           // Create visualization for each laser beam
           float angle = scan.angle_min;
           for (int i = 0; i < scan.ranges.Length; i++)
           {
               if (scan.ranges[i] >= scan.range_min && scan.ranges[i] <= scan.range_max)
               {
                   // Create a visualization sphere for each laser reading
                   GameObject laserPoint = GameObject.CreatePrimitive(PrimitiveType.Sphere);
                   laserPoint.transform.SetParent(laserOrigin);
                   laserPoint.transform.position = laserOrigin.position + 
                       Quaternion.Euler(0, Mathf.Rad2Deg * angle, 0) * 
                       laserOrigin.forward * (float)scan.ranges[i];
                   laserPoint.transform.localScale = Vector3.one * 0.05f;
   
                   // Remove the mesh collider component for performance
                   Destroy(laserPoint.GetComponent<MeshCollider>());
   
                   // Make it a child of the laser origin
                   laserPoint.GetComponent<Renderer>().material.color = Color.red;
               }
   
               angle += (float)scan.angle_increment;
           }
       }
   }
   ```

2. Attach this script to a new empty GameObject named "VisualizationManager".

### Task 5: Create and Configure the Main Scene

1. Organize your scene hierarchy in Unity:
   - Create an empty GameObject named "Robot"
   - Add child objects for each robot part (torso, head, limbs)
   - Position the robot in your environment

2. Create a launch point for your ROS connection:
   - In the Unity menu, go to ROS Settings
   - Set the ROS IP Address to your ROS machine (typically "127.0.0.1" for local)
   - Set the port to a free one (e.g., 10000)

3. Create a simple UI to monitor connection status:
   - Create a UI Text element (GameObject → UI → Text)
   - Create a C# script to update this text with connection status

### Task 6: Test the Unity-ROS Connection

1. Build and run your Unity scene.

2. In a separate terminal, run the ROS bridge to connect Unity and ROS:
   ```bash
   source /opt/ros/humble/setup.bash
   ros2 run ros_tcp_endpoint default_server_endpoint --ros-args -p ROS_IP:=127.0.0.1 -p ROS_TCP_PORT:=10000
   ```

3. Create a simple ROS node to publish test poses:
   ```python
   import rclpy
   from rclpy.node import Node
   from geometry_msgs.msg import PoseStamped
   import math
   import time
   
   class PosePublisher(Node):
       def __init__(self):
           super().__init__('pose_publisher')
           self.publisher = self.create_publisher(PoseStamped, 'unity_robot_pose', 10)
           timer_period = 0.1  # seconds
           self.timer = self.create_timer(timer_period, self.timer_callback)
           self.i = 0
   
       def timer_callback(self):
           msg = PoseStamped()
           msg.header.stamp = self.get_clock().now().to_msg()
           msg.header.frame_id = 'map'
           
           # Create a circular motion for visualization
           msg.pose.position.x = 0.0
           msg.pose.position.y = 2.0 * math.sin(self.i / 10.0)
           msg.pose.position.z = 1.0 + 2.0 * math.cos(self.i / 10.0)
           
           # Simple orientation
           msg.pose.orientation.w = 1.0
           
           self.publisher.publish(msg)
           self.i += 1
           
   def main(args=None):
       rclpy.init(args=args)
       pose_publisher = PosePublisher()
       rclpy.spin(pose_publisher)
       pose_publisher.destroy_node()
       rclpy.shutdown()
   
   if __name__ == '__main__':
       main()
   ```

4. Run the publisher node and observe the robot moving in Unity.

## Assessment

Complete the following to verify your understanding:

1. Create a more detailed humanoid robot model in Unity using imported 3D models instead of primitives
2. Implement visualization of joint angles received from ROS (e.g., using Unity's animation system)
3. Add visualization of camera data (point cloud or image overlay)
4. Create a Unity scene that matches your Gazebo environment as closely as possible
5. Document the advantages and disadvantages of Unity vs Gazebo for robotics visualization

## Resources

- [Unity Robotics Hub](https://github.com/Unity-Technologies/Unity-Robotics-Hub)
- [ROS-TCP-Connector](https://github.com/Unity-Technologies/ROS-TCP-Connector)
- [Unity Scripting API](https://docs.unity3d.com/ScriptReference/)