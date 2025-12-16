// @ts-check
import {themes as prismThemes} from 'prism-react-renderer';

/** @type {import('@docusaurus/types').Config} */
const config = {
  title: 'Physical AI & Humanoid Robotics Curriculum',
  tagline: 'A comprehensive 4-module curriculum for embodied artificial intelligence',
  favicon: 'img/favicon.ico',

  // Set the production url of your site here
  url: 'https://anam-noman.github.io',
  // Set the /<baseUrl>/ pathname under which your site is served
  // For GitHub pages deployment, it is often '/<org-name>/<repo-name>/'
  baseUrl: '/PHYSICAL-AI-ROBOTIC-BOOK/',

  // GitHub pages deployment config.
  organizationName: 'Anam-Noman', // Usually your GitHub org/user name.
  projectName: 'PHYSICAL-AI-ROBOTIC-BOOK', // Usually your repo name.
  deploymentBranch: 'gh-pages', // Branch that GitHub Pages will deploy from.

  onBrokenLinks: 'throw',
  onBrokenMarkdownLinks: 'warn',

  i18n: {
    defaultLocale: 'en',
    locales: ['en'],
  },

  presets: [
    [
      'classic',
      /** @type {import('@docusaurus/preset-classic').Options} */
      ({
        docs: {
          sidebarPath: './sidebars.js',
          editUrl: 'https://github.com/Anam-Noman/PHYSICAL-AI-ROBOTIC-BOOK/edit/main/',
        },
        blog: false, // Disable blog for curriculum
        theme: {
          customCss: './src/css/custom.css',
        },
      }),
    ],
  ],

  plugins: [
    // Add any additional plugins here
  ],

  themeConfig:
    /** @type {import('@docusaurus/preset-classic').ThemeConfig} */
    ({
      image: 'img/docusaurus-social-card.jpg',
      navbar: {
        title: 'Physical AI & Humanoid Robotic Book',
        logo: {
          alt: 'Humanroid Logo',
          src: 'img/logo.svg',
          width: 32,
          height: 32,
        },
        items: [
          {
            type: 'docSidebar',
            sidebarId: 'curriculumSidebar',
            position: 'left',
            label: 'Modules',
          },
          {
            href: 'https://github.com/Anam-Noman/PHYSICAL-AI-ROBOTIC-BOOK',
            label: 'GitHub',
            position: 'right',
          },
        ],
      },
      footer: {
        style: 'dark',
        links: [
          {
            title: 'Modules',
            items: [
              {
                label: 'Module 1: Robotic Nervous System',
                to: '/docs/module-1-ros-nervous-system',
              },
              {
                label: 'Module 2: Digital Twin',
                to: '/docs/module-2-digital-twin',
              },
              {
                label: 'Module 3: AI Robot Brain',
                to: '/docs/module-3-ai-brain',
              },
              {
                label: 'Module 4: Vision-Language-Action',
                to: '/docs/module-4-vla',
              },
            ],
          },
          {
            title: 'Community',
            items: [
              {
                label: 'Stack Overflow',
                href: 'https://stackoverflow.com/questions/tagged/physical-ai',
              },
              {
                label: 'Discord',
                href: 'https://discordapp.com/invite/physical-ai',
              },
            ],
          },
          {
            title: 'More',
            items: [
              {
                label: 'GitHub',
                href: 'https://github.com/Anam-Noman/PHYSICAL-AI-ROBOTIC-BOOK',
              },
            ],
          },
        ],
        copyright: `Copyright © ${new Date().getFullYear()} Physical AI Curriculum. Built with Docusaurus.`,
      },
      prism: {
        theme: prismThemes.github,
        darkTheme: prismThemes.dracula,
        additionalLanguages: ['bash', 'python', 'cpp', 'json', 'yaml', 'docker'],
      },
    }),
};

export default config;