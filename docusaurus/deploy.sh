#!/bin/bash
# Build the Docusaurus site
npm run build

# Store the current branch
CURRENT_BRANCH=$(git branch --show-current)

# Switch to the gh-pages branch
git checkout gh-pages

# Remove all files in the current directory except .git
rm -rf *

# Copy the built site from the build directory
cp -r build/* .

# Commit the changes
git add .
git commit -m "Deploy website - $(date)"

# Push to GitHub
git push origin gh-pages

# Return to the previous branch
git checkout $CURRENT_BRANCH