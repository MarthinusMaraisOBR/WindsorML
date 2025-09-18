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
