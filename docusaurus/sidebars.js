// @ts-check

/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  tutorialSidebar: [
    'intro',
    {
      type: 'category',
      label: 'Physical AI Concepts',
      items: ['physical-ai-overview', 'learning-algorithms', 'reinforcement-learning'],
    },
    {
      type: 'category',
      label: 'Humanoid Robotics',
      items: ['humanoid-design', 'control-systems', 'locomotion'],
    },
  ],
};

module.exports = sidebars;