// @ts-check

/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  curriculumSidebar: [
    {
      type: 'doc',
      id: 'module-1-ros-nervous-system/index', // Module 1 intro
      label: 'Module 1: The Robotic Nervous System (ROS 2)',
    },
    {
      type: 'category',
      label: 'Module 1: The Robotic Nervous System (ROS 2)',
      items: [
        'module-1-ros-nervous-system/week-1-introduction',
        'module-1-ros-nervous-system/week-2-foundations',
        'module-1-ros-nervous-system/week-3-5-ros-fundamentals',
        {
          type: 'category',
          label: 'Exercises',
          items: [
            'module-1-ros-nervous-system/exercises/ros-nodes-exercise',
            'module-1-ros-nervous-system/exercises/urdf-modeling-exercise',
            'module-1-ros-nervous-system/exercises/rclpy-integration-exercise',
          ],
        },
      ],
    },
    {
      type: 'doc',
      id: 'module-2-digital-twin/index', // Module 2 intro
      label: 'Module 2: The Digital Twin (Gazebo & Unity)',
    },
    {
      type: 'category',
      label: 'Module 2: The Digital Twin (Gazebo & Unity)',
      items: [
        'module-2-digital-twin/week-6-7-gazebo-simulation',
        {
          type: 'category',
          label: 'Exercises',
          items: [
            'module-2-digital-twin/exercises/gazebo-environment-exercise',
            'module-2-digital-twin/exercises/unity-visualization-exercise',
            'module-2-digital-twin/exercises/sensor-simulation-exercise',
          ],
        },
      ],
    },
    {
      type: 'doc',
      id: 'module-3-ai-brain/index', // Module 3 intro
      label: 'Module 3: The AI-Robot Brain (NVIDIA Isaac™)',
    },
    {
      type: 'category',
      label: 'Module 3: The AI-Robot Brain (NVIDIA Isaac™)',
      items: [
        'module-3-ai-brain/week-8-10-isaac-platform',
        {
          type: 'category',
          label: 'Exercises',
          items: [
            'module-3-ai-brain/vslam-exercise',
            'module-3-ai-brain/path-planning-exercise',
            'module-3-ai-brain/synthetic-data-exercise',
          ],
        },
      ],
    },
    {
      type: 'doc',
      id: 'module-4-vla/index', // Module 4 intro
      label: 'Module 4: Vision-Language-Action (VLA)',
    },
    {
      type: 'category',
      label: 'Module 4: Vision-Language-Action (VLA)',
      items: [
        'module-4-vla/week-11-13-conversational-robotics',
        {
          type: 'category',
          label: 'Exercises',
          items: [
            'module-4-vla/exercises/voice-command-exercise',
            'module-4-vla/exercises/cognitive-planning-exercise',
            'module-4-vla/exercises/vla-integration-exercise',
          ],
        },
      ],
    },
    {
      type: 'doc',
      id: 'capstone-project/autonomous-humanoid', // Capstone project
      label: 'Capstone Project: Autonomous Humanoid',
    },
    {
      type: 'category',
      label: 'Capstone Project: Autonomous Humanoid',
      items: [
        'capstone-project/autonomous-humanoid',
        'capstone-project/implementation-guide',
        'capstone-project/assessment-criteria',
      ],
    },
    {
      type: 'category',
      label: 'Reference and Tools',
      items: [
        'api-reference/index',
        'testing-framework',
        'deployment',
        'troubleshooting',
        'assessment-tools'
      ],
    },
  ],
};

export default sidebars;