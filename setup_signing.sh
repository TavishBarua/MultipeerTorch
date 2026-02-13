#!/bin/bash
# Quick signing setup script

echo "🔍 Finding your development teams..."
echo ""

# Try to find team IDs
PLIST_PATH="$HOME/Library/Preferences/com.apple.dt.Xcode.plist"

if [ -f "$PLIST_PATH" ]; then
    echo "✅ Found Xcode preferences"

    # List signing identities
    echo ""
    echo "📋 Your signing identities:"
    security find-identity -v -p codesigning | grep "Apple Development"

    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "📝 NEXT STEPS IN XCODE:"
    echo ""
    echo "1. If Xcode is open, close and reopen the project:"
    echo "   close Torch.xcodeproj"
    echo "   open Torch.xcodeproj"
    echo ""
    echo "2. In Xcode:"
    echo "   • Select 'Torch' project (left sidebar)"
    echo "   • Select 'Torch' target (under TARGETS)"
    echo "   • Go to 'Signing & Capabilities' tab"
    echo "   • Under 'Team' dropdown, select:"
    echo "     → tavishbarua@gmail.com (Personal Team)"
    echo ""
    echo "3. Xcode will automatically:"
    echo "   • Create a provisioning profile"
    echo "   • Enable code signing"
    echo "   • Allow you to build on device"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "Bundle ID: com.tavishbarua.Torch"
    echo "Signing: Automatic (configured)"
    echo ""
else
    echo "⚠️  Xcode preferences not found"
    echo "Please add your Apple ID in Xcode first:"
    echo "Xcode → Settings → Accounts → Add Apple ID"
fi
