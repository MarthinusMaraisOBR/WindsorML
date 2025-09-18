#!/bin/bash

echo "========================================================================="
echo "Verifying Geometry Switching Mechanism for 50 Windsor Bodies"
echo "========================================================================="

# Check if runAllGeometries updates the mesh dictionaries for each geometry
echo "Checking runAllGeometries script configuration..."
echo ""

# Check if the script updates surfaceFeatureExtractDict
echo "1. Checking if surfaceFeatureExtractDict gets updated:"
if grep -q "sed.*windsor.*surfaceFeatureExtractDict" runAllGeometries; then
    echo "   ✅ surfaceFeatureExtractDict will be updated for each geometry"
else
    echo "   ⚠️  WARNING: surfaceFeatureExtractDict might not update!"
    echo "   The script needs to update windsor_X.stl reference for each geometry"
fi

# Check if the script updates snappyHexMeshDict
echo ""
echo "2. Checking if snappyHexMeshDict gets updated:"
if grep -q "sed.*windsor.*snappyHexMeshDict" runAllGeometries; then
    echo "   ✅ snappyHexMeshDict will be updated for each geometry"
else
    echo "   ⚠️  WARNING: snappyHexMeshDict might not update!"
    echo "   The script needs to update windsor_X.stl and windsor_X.eMesh references"
fi

# Show current geometry references
echo ""
echo "3. Current geometry references in configuration files:"
echo "   surfaceFeatureExtractDict:"
grep "windsor.*\.stl" system/surfaceFeatureExtractDict | head -1
echo "   snappyHexMeshDict geometry:"
grep "windsor.*\.stl" system/snappyHexMeshDict | head -1
echo "   snappyHexMeshDict features:"
grep "windsor.*\.eMesh" system/snappyHexMeshDict | head -1

echo ""
echo "========================================================================="
echo "Creating geometry update fix if needed..."
echo "========================================================================="

cat > update_geometry_configs.sh << 'EOF'
#!/bin/bash
# Updates mesh configuration files for a specific Windsor geometry number

GEOM_NUM=$1

if [ -z "$GEOM_NUM" ]; then
    echo "Usage: $0 <geometry_number>"
    exit 1
fi

echo "Updating configuration for Windsor geometry $GEOM_NUM..."

# Update surfaceFeatureExtractDict
sed -i "s/windsor_[0-9]*\.stl/windsor_$GEOM_NUM.stl/g" system/surfaceFeatureExtractDict
echo "  ✅ Updated surfaceFeatureExtractDict"

# Update snappyHexMeshDict - STL references
sed -i "s/windsor_[0-9]*\.stl/windsor_$GEOM_NUM.stl/g" system/snappyHexMeshDict
echo "  ✅ Updated snappyHexMeshDict STL references"

# Update snappyHexMeshDict - eMesh references
sed -i "s/windsor_[0-9]*\.eMesh/windsor_$GEOM_NUM.eMesh/g" system/snappyHexMeshDict
echo "  ✅ Updated snappyHexMeshDict eMesh references"

# Verify updates
echo ""
echo "Verification:"
echo -n "  surfaceFeatureExtractDict: "
grep -o "windsor_[0-9]*\.stl" system/surfaceFeatureExtractDict | head -1
echo -n "  snappyHexMeshDict STL: "
grep -o "windsor_[0-9]*\.stl" system/snappyHexMeshDict | head -1
echo -n "  snappyHexMeshDict eMesh: "
grep -o "windsor_[0-9]*\.eMesh" system/snappyHexMeshDict | head -1
EOF

chmod +x update_geometry_configs.sh
echo "✅ Created update_geometry_configs.sh"

echo ""
echo "========================================================================="
echo "IMPORTANT: Before running all geometries"
echo "========================================================================="
echo ""
echo "If runAllGeometries doesn't update geometry references automatically,"
echo "you'll need to add these lines inside the loop (after 'echo Running geometry \$i'):"
echo ""
echo "    # Update mesh configuration files for current geometry"
echo "    ./update_geometry_configs.sh \$i"
echo ""
echo "Or manually test with one geometry first:"
echo "    ./update_geometry_configs.sh 2"
echo "    ./runSingleGeometry 2"
echo ""
echo "========================================================================="
