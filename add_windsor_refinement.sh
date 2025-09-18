#!/bin/bash

echo "========================================================================="
echo "Adding Windsor to refinementSurfaces in snappyHexMeshDict"
echo "========================================================================="

# Backup the original file
if [ ! -f "system/snappyHexMeshDict.backup_refinement" ]; then
    cp system/snappyHexMeshDict system/snappyHexMeshDict.backup_refinement
    echo "✅ Backed up original snappyHexMeshDict"
fi

# Check current refinementSurfaces section
echo ""
echo "Current refinementSurfaces configuration:"
echo "-----------------------------------------"
grep -A 30 "refinementSurfaces" system/snappyHexMeshDict | head -35

echo ""
echo "Fixing refinementSurfaces section..."
echo "-----------------------------------------"

# Create a Python script to properly add Windsor to refinementSurfaces
cat > add_windsor_refinement.py << 'EOPYTHON'
#!/usr/bin/env python3
import re
import sys

# Read the file
with open('system/snappyHexMeshDict', 'r') as f:
    content = f.read()

# Check if windsor is already in refinementSurfaces
if re.search(r'refinementSurfaces.*?\{.*?windsor', content, re.DOTALL):
    print("Windsor already in refinementSurfaces, updating configuration...")
    sys.exit(0)

# Find the refinementSurfaces section
pattern = r'(refinementSurfaces\s*\{)'
replacement = r'''\1
        windsor
        {
            level (5 6);  // min and max refinement levels
            
            patchInfo
            {
                type wall;
            }
        }
'''

# Replace the pattern
new_content = re.sub(pattern, replacement, content)

# Also update features section to include windsor eMesh file if not present
if 'features' in new_content and 'windsor' not in new_content.split('features')[1].split('refinementSurfaces')[0]:
    # Find features section and add windsor eMesh
    features_pattern = r'(features\s*\(\s*)'
    features_replacement = r'''\1
        {
            file "windsor_1.eMesh";
            level 5;
        }
    '''
    new_content = re.sub(features_pattern, features_replacement, new_content)

# Write the updated content
with open('system/snappyHexMeshDict', 'w') as f:
    f.write(new_content)

print("✅ Added Windsor to refinementSurfaces")
EOPYTHON

python3 add_windsor_refinement.py

echo ""
echo "Verifying the update..."
echo "-----------------------------------------"

# Check if windsor is now in refinementSurfaces
if grep -A 20 "refinementSurfaces" system/snappyHexMeshDict | grep -q "windsor"; then
    echo "✅ Windsor successfully added to refinementSurfaces!"
    echo ""
    echo "Windsor configuration in refinementSurfaces:"
    grep -A 10 "refinementSurfaces" system/snappyHexMeshDict | grep -A 8 "windsor" | head -12
else
    echo "⚠️  Manual intervention needed. Opening the file for manual edit..."
    echo ""
    echo "Please add this to the refinementSurfaces section in system/snappyHexMeshDict:"
    echo ""
    cat << 'EOF'
    refinementSurfaces
    {
        windsor
        {
            level (5 6);  // min and max refinement levels
            
            patchInfo
            {
                type wall;
            }
        }
    }
EOF
fi

echo ""
echo "========================================================================="
echo "Next Steps:"
echo "========================================================================="
echo "1. Clean the old mesh: ./allclean"
echo "2. Generate new mesh: ./Allmesh"
echo "3. Verify Windsor patch: checkMesh | grep -A 30 boundary"
echo "4. View in ParaView: paraview case.foam"
echo ""
echo "The Windsor body should now appear as a wall patch in the mesh!"
echo "========================================================================="

# Create a final check script
cat > check_windsor_patch.sh << 'EOF'
#!/bin/bash
echo "Checking for Windsor patch in mesh..."
if checkMesh 2>&1 | grep -q "windsor"; then
    echo "✅ Windsor patch found in mesh!"
    checkMesh 2>&1 | grep -A 2 "windsor"
else
    echo "❌ Windsor patch NOT found in mesh"
    echo "Available patches:"
    checkMesh 2>&1 | grep -A 20 "boundary" | grep "type"
fi
EOF
chmod +x check_windsor_patch.sh

echo ""
echo "Created check_windsor_patch.sh for verification after meshing"
