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
