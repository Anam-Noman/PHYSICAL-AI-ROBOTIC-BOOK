using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using RosMessageTypes.Std;
using RosMessageTypes.Geometry;
using Unity.Robotics.ROSTCPConnector;
using Unity.Robotics.ROSTCPConnector.MessageTypes;

public class ROSConnection : MonoBehaviour
{
    [SerializeField]
    private string rosIPAddress = "127.0.0.1";
    [SerializeField]
    private int rosPort = 10000;
    
    private ROSConnection ros;
    
    // Robot state variables
    private Vector3 robotPosition = Vector3.zero;
    private Quaternion robotRotation = Quaternion.identity;
    private Vector3[] jointPositions = new Vector3[20]; // Assuming max 20 joints
    
    // Sensor data topics
    private const string JOINT_STATES_TOPIC = "/joint_states";
    private const string ODOMETRY_TOPIC = "/odom";
    private const string IMU_TOPIC = "/imu";
    
    // Publishers for sending commands to ROS
    private ROSConnection.ROS subscriber;
    private ROSConnection.ROS publisher;
    
    void Start()
    {
        // Connect to ROS
        ros = ROSConnection.GetOrCreateInstance();
        ros.Initialize(rosIPAddress, rosPort);
        
        // Subscribe to ROS topics
        ros.Subscribe<sensor_msgs.JointStateMsg>(JOINT_STATES_TOPIC, OnJointStateReceived);
        ros.Subscribe<nav_msgs.OdometryMsg>(ODOMETRY_TOPIC, OnOdometryReceived);
        ros.Subscribe<sensor_msgs.ImuMsg>(IMU_TOPIC, OnImuReceived);
        
        Debug.Log($"Connected to ROS at {rosIPAddress}:{rosPort}");
    }
    
    // Callback for receiving joint states from ROS
    private void OnJointStateReceived(sensor_msgs.JointStateMsg jointState)
    {
        if (jointState.position.Length > 0)
        {
            // Update joint positions for robot visualization
            for (int i = 0; i < Mathf.Min(jointState.position.Length, jointPositions.Length); i++)
            {
                // Convert joint angle to position (simplified - actual implementation would depend on joint type)
                float angle = (float)jointState.position[i];
                
                // For a revolute joint, this would rotate a joint around its axis
                // We'll store the angle as a position-like value for this example
                jointPositions[i] = new Vector3(angle, 0, 0);
            }
            
            // Update robot model in Unity based on joint positions
            UpdateRobotModel();
        }
    }
    
    // Callback for receiving odometry from ROS
    private void OnOdometryReceived(nav_msgs.OdometryMsg odom)
    {
        // Update robot position from odometry
        robotPosition = new Vector3(
            (float)odom.pose.pose.position.x,
            (float)odom.pose.pose.position.y,
            (float)odom.pose.pose.position.z
        );
        
        robotRotation = new Quaternion(
            (float)odom.pose.pose.orientation.x,
            (float)odom.pose.pose.orientation.y,
            (float)odom.pose.pose.orientation.z,
            (float)odom.pose.pose.orientation.w
        );
        
        // Update robot position in Unity
        UpdateRobotPosition();
    }
    
    // Callback for receiving IMU data from ROS
    private void OnImuReceived(sensor_msgs.ImuMsg imu)
    {
        // Use IMU data if needed for more precise orientation
        Quaternion imuRotation = new Quaternion(
            (float)imu.orientation.x,
            (float)imu.orientation.y,
            (float)imu.orientation.z,
            (float)imu.orientation.w
        );
        
        // In this example, we might use this to blend with odometry data
        // for more accurate orientation representation
    }
    
    // Update the robot model based on joint positions
    private void UpdateRobotModel()
    {
        // This is a simplified example - in practice, this would involve
        // updating each joint of the humanoid model based on the received angles
        GameObject robot = GameObject.FindGameObjectWithTag("Robot");
        if (robot != null)
        {
            // Example: Update a simple joint (in reality, this would be more complex)
            Transform[] joints = robot.GetComponentsInChildren<Transform>();
            
            for (int i = 0; i < Mathf.Min(jointPositions.Length, joints.Length - 1); i++)
            {
                // Skip the root transform (i+1 to skip root)
                Transform joint = joints[i + 1];
                // Apply rotation based on joint position
                joint.Rotate(Vector3.up, jointPositions[i].x * Mathf.Rad2Deg);
            }
        }
    }
    
    // Update robot position in Unity
    private void UpdateRobotPosition()
    {
        GameObject robot = GameObject.FindGameObjectWithTag("Robot");
        if (robot != null)
        {
            robot.transform.position = robotPosition;
            robot.transform.rotation = robotRotation;
        }
    }
    
    // Example method to send a command to ROS
    public void SendTwistCommand(float linearX, float angularZ)
    {
        geometry_msgs.TwistMsg cmd = new geometry_msgs.TwistMsg();
        cmd.linear = new geometry_msgs.Vector3Msg(linearX, 0, 0);
        cmd.angular = new geometry_msgs.Vector3Msg(0, 0, angularZ);
        
        ros.Publish("/cmd_vel", cmd);
    }
    
    // Example method to send joint commands to ROS
    public void SendJointCommands(double[] positions)
    {
        sensor_msgs.JointStateMsg jointCmd = new sensor_msgs.JointStateMsg();
        jointCmd.name = new string[positions.Length];
        jointCmd.position = positions;
        
        // Set joint names (these should match your URDF model)
        for (int i = 0; i < positions.Length; i++)
        {
            jointCmd.name[i] = "joint_" + i; // Replace with actual joint names
        }
        
        jointCmd.header = new std_msgs.HeaderMsg();
        jointCmd.header.stamp = new builtin_interfaces.TimeMsg();
        jointCmd.header.frame_id = "base_link";
        
        ros.Publish("/joint_commands", jointCmd);
    }
    
    void OnDestroy()
    {
        // Clean up ROS connection
        if (ros != null)
        {
            ros = null;
        }
    }
}