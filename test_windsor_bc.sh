#!/bin/bash
echo "Testing boundary conditions for windsor patch..."
source /home/g19user/OpenFOAM-v2412/etc/bashrc

# Check if mesh has windsor patch
if checkMesh 2>&1 | grep -q "windsor"; then
    echo "✅ Mesh has windsor patch"
else
    echo "❌ Mesh does not have windsor patch - need to remesh"
fi

# Check if BCs match
for file in 0/U 0/p 0/k; do
    echo -n "$file: "
    if grep -q "windsor" "$file"; then
        echo "✅ has windsor BC"
    else
        echo "❌ missing windsor BC"
    fi
done
