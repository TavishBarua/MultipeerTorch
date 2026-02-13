#!/bin/bash

# Push all branches to GitHub (tavishbarua/MultipeerTorch)

echo "🚀 Pushing all branches to GitHub..."
echo ""

# First, create the repository on GitHub if it doesn't exist
echo "⚠️  Make sure you've created the repository on GitHub first:"
echo "   https://github.com/new"
echo "   Repository name: MultipeerTorch"
echo "   (Don't initialize with README, .gitignore, or license)"
echo ""
read -p "Press Enter when repository is created..."

# Push all branches
echo ""
echo "📤 Pushing main branch..."
git push -u origin main

echo ""
echo "📤 Pushing phase-1 branch..."
git push -u origin phase-1

echo ""
echo "📤 Pushing phase-2 branch..."
git push -u origin phase-2

echo ""
echo "✅ All branches pushed successfully!"
echo ""
echo "🔗 View your repository at:"
echo "   https://github.com/tavishbarua/MultipeerTorch"
echo ""
echo "📦 Branches:"
echo "   - main: Initial commit"
echo "   - phase-1: Complete Phase 1 MVP (PROTECTED)"
echo "   - phase-2: Phase 2 development (ACTIVE)"
