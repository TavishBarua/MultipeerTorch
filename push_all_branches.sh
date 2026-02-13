#!/bin/bash

echo "🚀 Pushing all branches to GitHub (TavishBarua/MultipeerTorch)"
echo ""
echo "You will be prompted for credentials:"
echo "  Username: TavishBarua"
echo "  Password: [Your Personal Access Token]"
echo ""
echo "Get token at: https://github.com/settings/tokens"
echo "(Create with 'repo' scope if you don't have one)"
echo ""

# Push all branches
git push -u origin main && \
git push -u origin phase-1 && \
git push -u origin phase-2

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ All branches pushed successfully!"
    echo ""
    echo "🔗 View at: https://github.com/TavishBarua/MultipeerTorch"
    echo ""
    echo "📦 Branches:"
    echo "   - main: Initial commit"
    echo "   - phase-1: Phase 1 MVP (PROTECTED)"
    echo "   - phase-2: Phase 2 development (ACTIVE)"
else
    echo ""
    echo "❌ Push failed. Check your credentials and try again."
fi
