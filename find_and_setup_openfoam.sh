#!/bin/bash

echo "========================================================================="
echo "OpenFOAM Environment Finder and Setup Script"
echo "========================================================================="

# Common OpenFOAM installation locations
POSSIBLE_LOCATIONS=(
    "/usr/lib/openfoam/openfoam2412/etc/bashrc"
    "/opt/openfoam2412/etc/bashrc"
    "/opt/OpenFOAM/OpenFOAM-v2412/etc/bashrc"
    "/opt/openfoam/openfoam2412/etc/bashrc"
    "$HOME/OpenFOAM/OpenFOAM-v2412/etc/bashrc"
    "$HOME/OpenFOAM/OpenFOAM-2412/etc/bashrc"
    "/usr/lib/openfoam/openfoam2306/etc/bashrc"
    "/opt/openfoam2306/etc/bashrc"
    "/opt/OpenFOAM/OpenFOAM-v2306/etc/bashrc"
)

echo "Searching for OpenFOAM installation..."
echo ""

FOUND_BASHRC=""

# Check each possible location
for location in "${POSSIBLE_LOCATIONS[@]}"; do
    if [ -f "$location" ]; then
        echo "  ✅ Found OpenFOAM bashrc at: $location"
        FOUND_BASHRC="$location"
        break
    fi
done

# If not found in standard locations, search the system
if [ -z "$FOUND_BASHRC" ]; then
    echo "  Searching system for OpenFOAM installation..."
    
    # Search in /opt
    if [ -d "/opt" ]; then
        SEARCH_OPT=$(find /opt -name "bashrc" -path "*OpenFOAM*/etc/*" -o -path "*openfoam*/etc/*" 2>/dev/null | head -1)
        if [ -n "$SEARCH_OPT" ]; then
            echo "  ✅ Found in /opt: $SEARCH_OPT"
            FOUND_BASHRC="$SEARCH_OPT"
        fi
    fi
    
    # Search in /usr
    if [ -z "$FOUND_BASHRC" ] && [ -d "/usr" ]; then
        SEARCH_USR=$(find /usr -name "bashrc" -path "*OpenFOAM*/etc/*" -o -path "*openfoam*/etc/*" 2>/dev/null | head -1)
        if [ -n "$SEARCH_USR" ]; then
            echo "  ✅ Found in /usr: $SEARCH_USR"
            FOUND_BASHRC="$SEARCH_USR"
        fi
    fi
    
    # Search in home directory
    if [ -z "$FOUND_BASHRC" ] && [ -d "$HOME" ]; then
        SEARCH_HOME=$(find $HOME -name "bashrc" -path "*OpenFOAM*/etc/*" -o -path "*openfoam*/etc/*" 2>/dev/null | head -1)
        if [ -n "$SEARCH_HOME" ]; then
            echo "  ✅ Found in home: $SEARCH_HOME"
            FOUND_BASHRC="$SEARCH_HOME"
        fi
    fi
fi

echo ""

if [ -n "$FOUND_BASHRC" ]; then
    echo "========================================================================="
    echo "OpenFOAM Installation Found!"
    echo "========================================================================="
    echo ""
    echo "To use OpenFOAM in your current terminal session, run:"
    echo ""
    echo "  source $FOUND_BASHRC"
    echo ""
    echo "To make it permanent, add this line to your ~/.bashrc file:"
    echo ""
    echo "  echo 'source $FOUND_BASHRC' >> ~/.bashrc"
    echo ""
    
    # Try to source it and test
    echo "Testing the installation..."
    source "$FOUND_BASHRC" 2>/dev/null
    
    if command -v blockMesh &> /dev/null; then
        echo "  ✅ OpenFOAM commands are available!"
        echo "  OpenFOAM version: $WM_PROJECT_VERSION"
    else
        echo "  ⚠️  OpenFOAM sourced but commands not found in PATH"
        echo "  This might require a new terminal session"
    fi
    
    # Create a convenience script
    echo ""
    echo "Creating convenience script: setup_foam.sh"
    cat > setup_foam.sh << EOF
#!/bin/bash
# OpenFOAM Setup Script - Generated automatically
source $FOUND_BASHRC
echo "OpenFOAM \$WM_PROJECT_VERSION environment loaded"
EOF
    chmod +x setup_foam.sh
    echo "  ✅ Created setup_foam.sh in current directory"
    echo "  You can source this anytime with: source ./setup_foam.sh"
    
else
    echo "========================================================================="
    echo "OpenFOAM Installation Not Found!"
    echo "========================================================================="
    echo ""
    echo "OpenFOAM doesn't appear to be installed in standard locations."
    echo ""
    echo "Please check:"
    echo "1. Is OpenFOAM installed? Try: apt list --installed | grep -i openfoam"
    echo "2. Check your installation method (apt, compiled from source, etc.)"
    echo "3. Look for OpenFOAM directories manually:"
    echo "   ls /opt/ | grep -i foam"
    echo "   ls /usr/lib/ | grep -i foam"
    echo ""
    echo "If you know where OpenFOAM is installed, you can manually source it:"
    echo "  source /path/to/openfoam/etc/bashrc"
fi

echo ""
echo "========================================================================="

# Now fix the forceCoeffs issue if we're in the right directory
if [ -f "system/controlDict" ] && [ -f "system/forceCoeffs1" ]; then
    echo "Fixing forceCoeffs reference issue..."
    if [ ! -f "system/forceCoeffs" ]; then
        ln -sf forceCoeffs1 system/forceCoeffs
        echo "  ✅ Created symbolic link: system/forceCoeffs -> system/forceCoeffs1"
    else
        echo "  ✅ system/forceCoeffs already exists"
    fi
fi
