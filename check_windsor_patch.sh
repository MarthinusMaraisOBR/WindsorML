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
