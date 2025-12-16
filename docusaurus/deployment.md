---
title: Deployment Guide
sidebar_position: 8
---

# Deployment Guide

## Overview

This guide explains how to deploy the Physical AI & Humanoid Robotics curriculum documentation to GitHub Pages. The curriculum is built using Docusaurus, which provides a streamlined process for generating and deploying static websites.

## Prerequisites

Before deploying, ensure you have:

1. A GitHub account
2. Repository access for the curriculum repository
3. Node.js and npm installed locally
4. Git installed locally
5. Completed all documentation in the Docusaurus structure

## Local Deployment Process

### 1. Install Dependencies

First, ensure all dependencies are installed:

```bash
cd docusaurus
npm install
```

### 2. Build the Documentation Site

Create a production build of the site:

```bash
npm run build
```

This command generates a `build` directory with static HTML files optimized for deployment.

### 3. Test Locally

Before deploying, test the build locally:

```bash
npm run serve
```

This hosts the built site at `http://localhost:3000` for preview.

## GitHub Pages Deployment

### Method 1: Using GitHub Actions (Recommended)

#### 1. Configure GitHub Actions

Create `.github/workflows/deploy.yml`:

```yaml
name: Deploy to GitHub Pages

on:
  push:
    branches: [ main ]
  workflow_dispatch:

jobs:
  deploy:
    name: Deploy to GitHub Pages
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: actions/setup-node@v3
        with:
          node-version: 18
          cache: npm

      - name: Install dependencies
        run: |
          cd docusaurus
          npm install

      - name: Build website
        run: |
          cd docusaurus
          npm run build

      - name: Deploy to GitHub Pages
        uses: peaceiris/actions-gh-pages@v3
        with:
          github_token: ${{ secrets.GITHUB_TOKEN }}
          publish_dir: ./docusaurus/build
          user_name: github-actions[bot]
          user_email: 41898282+github-actions[bot]@users.noreply.github.com
```

#### 2. Enable GitHub Pages

1. Go to your repository on GitHub
2. Navigate to **Settings** → **Pages**
3. Select **GitHub Actions** as the source
4. Save the settings

### Method 2: Manual Deployment

#### 1. Configure Docusaurus for GitHub Pages

Update `docusaurus.config.js` with your deployment settings:

```javascript
// docusaurus.config.js
module.exports = {
  // ...
  url: 'https://your-organization.github.io',
  baseUrl: '/physical-ai-humanoid-curriculum/',
  projectName: 'physical-ai-humanoid-curriculum', // GitHub repo name
  organizationName: 'your-organization', // GitHub organization/username
  // ...
  onBrokenLinks: 'throw',
  onBrokenMarkdownLinks: 'warn',
  // ...
};
```

#### 2. Build and Deploy

```bash
cd docusaurus
npm run build
```

#### 3. Deploy Manually

Create a new branch for deployment:

```bash
git clone https://github.com/your-organization/physical-ai-humanoid-curriculum.git
cd physical-ai-humanoid-curriculum
git checkout -b gh-pages
rm -rf *  # Remove all content
# Copy build output to root
cp -r ../physical-ai-humanoid-curriculum/docusaurus/build/* .
git add .
git commit -m "Deploy documentation to GitHub Pages"
git push origin gh-pages
```

#### 4. Enable GitHub Pages in Repo Settings

1. Go to your repository on GitHub
2. Navigate to **Settings** → **Pages**
3. Under **Source**, select **Deploy from a branch**
4. Choose the `gh-pages` branch and `/ (root)` folder
5. Click **Save**

## Custom Domain Deployment

If using a custom domain:

### 1. Configure DNS

Add a CNAME record pointing to your GitHub Pages URL:
```
Type: CNAME
Name: docs (or @ for root domain)
Value: your-username.github.io
```

### 2. Update Docusaurus Configuration

Add your custom domain to `docusaurus.config.js`:

```javascript
module.exports = {
  // ...
  url: 'https://docs.yourdomain.com',
  baseUrl: '/',
  // ...
};
```

### 3. Add CNAME File

Create `docusaurus/static/CNAME` with your domain:

```
docs.yourdomain.com
```

## Deployment Best Practices

### 1. Versioning Documentation

Tag releases to maintain versioned documentation:

```bash
# Create a release tag
git tag -a v1.0.0 -m "Curriculum Release 1.0.0"
git push origin v1.0.0
```

### 2. Pre-deployment Checklist

Before deploying, verify:

- [ ] All documentation is complete and accurate
- [ ] All internal links work correctly
- [ ] Images and assets are properly referenced
- [ ] Build process completes without errors (`npm run build`)
- [ ] Local preview is satisfactory (`npm run serve`)
- [ ] Mobile responsiveness is maintained
- [ ] Search functionality works

### 3. Deployment Testing

After deployment:

1. Verify the site loads correctly
2. Test navigation across all modules
3. Check that search functionality works
4. Validate all links point to correct destinations
5. Test on different browsers and devices

## Troubleshooting Common Issues

### Site Not Loading After Deployment

Issue: GitHub Pages shows a 404 error
Solution:
1. Verify the `gh-pages` branch exists and contains built files
2. Check repository Settings -> Pages shows the correct source branch
3. Ensure `baseUrl` in `docusaurus.config.js` matches your GitHub Pages URL

### Assets Not Loading

Issue: CSS, JavaScript, or images not loading
Solution:
1. Verify `static` directory files are in the root of the built site
2. Check that asset paths are correctly relative to the `baseUrl`
3. Confirm build completes without errors

### Incorrect Base URL

Issue: Site works locally but not on GitHub Pages
Solution: Ensure `baseUrl` in `docusaurus.config.js` matches GitHub Pages subdirectory:
- User/Organization site: `baseUrl: '/repository-name/'`
- Project site: `baseUrl: '/repository-name/'`

### Search Not Working

Issue: Docusaurus search returns no results
Solution:
1. Verify `@docusaurus/preset-classic` is configured with `docs: { ... }`
2. Check that search plugin is properly enabled
3. Wait a few minutes for search index to build after deployment

## Updating Deployed Documentation

### Process for Updates

1. Make changes in the `main` branch
2. Commit and push changes
3. If using GitHub Actions, deployment happens automatically
4. If manual, repeat the build and deployment steps
5. Verify changes appear on the live site

### Hotfix Process

For urgent fixes:

1. Create a hotfix branch from main
2. Make the required changes
3. Merge to main with a pull request
4. Trigger deployment (if using actions) or deploy manually

## Performance Optimization

### Image Optimization

Optimize images before adding to documentation:

```bash
# Install image optimization tools
npm install -g imagemin imagemin-pngquant imagemin-mozjpeg

# Optimize images
imagemin src/img/* --plugin=pngquant --out-dir=src/img/
```

### Build Optimization

Configure Docusaurus for better performance:

```javascript
// docusaurus.config.js
module.exports = {
  // ...
  plugins: [
    [
      '@docusaurus/plugin-content-docs',
      {
        // Optimize for large documentation
        showLastUpdateAuthor: true,
        showLastUpdateTime: true,
        editUrl: 'https://github.com/your-org/repo/edit/main/',
      },
    ],
  ],
  themes: [
    [
      '@docusaurus/theme-classic',
      {
        // Optimize search
        customCss: require.resolve('./src/css/custom.css'),
      },
    ],
    [
      '@docusaurus/theme-search-algolia',
      {
        // Configure search
        apiKey: process.env.ALGOLIA_API_KEY,
        indexName: 'your-index-name',
        contextualSearch: true,
      },
    ],
  ],
};
```

## Monitoring and Analytics

### Setting Up Analytics

Add Google Analytics to track traffic:

```javascript
// docusaurus.config.js
module.exports = {
  // ...
  themes: [
    [
      '@docusaurus/theme-classic',
      {
        gtag: {
          trackingID: 'GA-TRACKING-ID',
          anonymizeIP: true,
        },
      },
    ],
  ],
};
```

This deployment guide ensures you can successfully deploy and maintain the Physical AI & Humanoid Robotics curriculum documentation for public access.