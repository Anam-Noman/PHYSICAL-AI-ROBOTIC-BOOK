# Physical AI & Humanoid Robotics Curriculum

This is the documentation website for the Physical AI & Humanoid Robotics Curriculum, built with Docusaurus.

## Installation

```bash
npm install
```

## Local Development

```bash
npm start
```

This command starts a local development server and opens up a browser window. Most changes are reflected live without having to restart the server.

## Build

```bash
npm run build
```

This command generates static content into the `build` directory and can be served using any static contents hosting service.

## Deployment

Using SSH:

```bash
USE_SSH=true npm run deploy
```

Not using SSH:

```bash
GH_TOKEN=<GITHUB_TOKEN> npm run deploy
```

For more details on deployment, refer to the [Docusaurus documentation](https://docusaurus.io/docs/deployment).

## Curriculum Structure

The curriculum is organized into 4 modules:

1. **Module 1: The Robotic Nervous System (ROS 2)** - Covers ROS 2 fundamentals, nodes, topics, services, and basic robot control
2. **Module 2: The Digital Twin (Gazebo & Unity)** - Focuses on simulation with Gazebo and visualization with Unity
3. **Module 3: The AI-Robot Brain (NVIDIA Isaac™)** - Explores AI perception, navigation, and manipulation using Isaac
4. **Module 4: Vision-Language-Action (VLA)** - Integrates voice recognition, LLMs, and action planning

Each module contains weekly content with exercises and practical assignments leading to a capstone project.