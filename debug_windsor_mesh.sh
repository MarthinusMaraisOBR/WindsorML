#!/bin/bash

echo "========================================================================="
echo "Windsor Body Mesh Debugging Script"
echo "========================================================================="

# Source OpenFOAM if needed
if [ -z "$WM_PROJECT_VERSION" ]; then
    source /home/g19user/OpenFOAM-v2412/etc/bashrc
fi

echo "Running comprehensive mesh diagnostics..."
echo ""

# 1. Check STL file
echo "Step 1: Checking Windsor STL file presence and validity"
echo "--------------------------------------------------------"

# Find which Windsor geometry we're using
if [ -f "system/snappyHexMeshDict" ]; then
    WINDSOR_STL=$(grep -o "windsor_[0-9]*\.stl" system/snappyHexMeshDict | head -1)
    if [ -z "$WINDSOR_STL" ]; then
        echo "  ❌ No windsor_*.stl reference found in snappyHexMeshDict"
        echo "  Checking for any STL references:"
        grep "\.stl" system/snappyHexMeshDict
    else
        echo "  ✅ Found STL reference: $WINDSOR_STL"
        
        # Check if file exists
        if [ -f "constant/triSurface/$WINDSOR_STL" ]; then
            echo "  ✅ STL file exists: constant/triSurface/$WINDSOR_STL"
            # Check file size
            FILE_SIZE=$(ls -lh constant/triSurface/$WINDSOR_STL | awk '{print $5}')
            echo "  File size: $FILE_SIZE"
            
            # Check STL validity
            echo "  Checking STL validity with surfaceCheck..."
            surfaceCheck constant/triSurface/$WINDSOR_STL > log.surfaceCheck 2>&1
            if grep -q "Surface is closed" log.surfaceCheck; then
                echo "  ✅ STL surface is closed (watertight)"
            else
                echo "  ⚠️  STL surface might not be closed"
            fi
            
            # Get STL statistics
            grep "points:" log.surfaceCheck
            grep "triangles:" log.surfaceCheck
            grep "Bounding Box" log.surfaceCheck
        else
            echo "  ❌ STL file NOT FOUND: constant/triSurface/$WINDSOR_STL"
            echo "  Available STL files:"
            ls -la constant/triSurface/*.stl 2>/dev/null || echo "    No STL files found!"
        fi
    fi
else
    echo "  ❌ system/snappyHexMeshDict not found!"
fi

echo ""
echo "Step 2: Checking surfaceFeatureExtractDict"
echo "--------------------------------------------------------"

if [ -f "system/surfaceFeatureExtractDict" ]; then
    echo "  Searching for Windsor body configuration..."
    
    # Check if Windsor is mentioned
    if grep -q "windsor" system/surfaceFeatureExtractDict; then
        echo "  ✅ Windsor body found in surfaceFeatureExtractDict"
        echo "  Configuration:"
        grep -A 10 -B 2 "windsor" system/surfaceFeatureExtractDict | head -15
    else
        echo "  ❌ Windsor body NOT configured in surfaceFeatureExtractDict!"
        echo "  Current surfaces configured:"
        grep "\.stl" system/surfaceFeatureExtractDict
        echo ""
        echo "  📝 Need to add Windsor configuration to surfaceFeatureExtractDict"
    fi
    
    # Check for eMesh files
    echo ""
    echo "  Checking for generated eMesh files:"
    if [ -f "constant/triSurface/${WINDSOR_STL%.stl}.eMesh" ]; then
        echo "  ✅ Found eMesh file: constant/triSurface/${WINDSOR_STL%.stl}.eMesh"
    else
        echo "  ❌ No eMesh file found for $WINDSOR_STL"
        echo "  Available eMesh files:"
        ls -la constant/triSurface/*.eMesh 2>/dev/null || echo "    No eMesh files found!"
    fi
else
    echo "  ❌ system/surfaceFeatureExtractDict not found!"
fi

echo ""
echo "Step 3: Checking snappyHexMeshDict configuration"
echo "--------------------------------------------------------"

if [ -f "system/snappyHexMeshDict" ]; then
    echo "  Checking geometry section..."
    
    # Check geometry section
    if grep -q "windsor.*\.stl" system/snappyHexMeshDict; then
        echo "  ✅ Windsor STL found in geometry section"
        
        # Check the configuration
        echo "  Extracting Windsor geometry configuration:"
        awk '/windsor.*\.stl/,/}/' system/snappyHexMeshDict | head -20
    else
        echo "  ❌ Windsor STL NOT found in geometry section!"
        echo "  Current geometry entries:"
        grep -A 5 "geometry" system/snappyHexMeshDict | grep "\.stl"
    fi
    
    echo ""
    echo "  Checking castellatedMeshControls..."
    
    # Check if Windsor is in refinement surfaces
    if grep -A 50 "refinementSurfaces" system/snappyHexMeshDict | grep -q "windsor"; then
        echo "  ✅ Windsor found in refinementSurfaces"
        echo "  Configuration:"
        grep -A 10 "refinementSurfaces" system/snappyHexMeshDict | grep -A 8 "windsor"
    else
        echo "  ❌ Windsor NOT found in refinementSurfaces!"
    fi
    
    echo ""
    echo "  Checking if mesh generation steps are enabled:"
    grep "castellatedMesh" system/snappyHexMeshDict | head -1
    grep "snap" system/snappyHexMeshDict | head -1
    grep "addLayers" system/snappyHexMeshDict | head -1
else
    echo "  ❌ system/snappyHexMeshDict not found!"
fi

echo ""
echo "Step 4: Checking log files for errors"
echo "--------------------------------------------------------"

# Check surfaceFeatureExtract log
if [ -f "log.surfaceFeatureExtract" ]; then
    echo "  Checking log.surfaceFeatureExtract..."
    if grep -q "ERROR\|FATAL" log.surfaceFeatureExtract; then
        echo "  ❌ Errors found in surfaceFeatureExtract:"
        grep "ERROR\|FATAL" log.surfaceFeatureExtract
    else
        echo "  ✅ No errors in surfaceFeatureExtract"
        if grep -q "windsor" log.surfaceFeatureExtract; then
            echo "  ✅ Windsor processing found in log"
        else
            echo "  ⚠️  No Windsor processing found in log"
        fi
    fi
fi

# Check snappyHexMesh log
if [ -f "log.snappyHexMesh" ]; then
    echo ""
    echo "  Checking log.snappyHexMesh..."
    if grep -q "ERROR\|FATAL" log.snappyHexMesh; then
        echo "  ❌ Errors found in snappyHexMesh:"
        grep "ERROR\|FATAL" log.snappyHexMesh | head -5
    else
        echo "  ✅ No fatal errors in snappyHexMesh"
    fi
    
    # Check if Windsor was processed
    if grep -q "windsor" log.snappyHexMesh; then
        echo "  ✅ Windsor mentioned in snappyHexMesh log"
        echo "  Surface refinement info:"
        grep -A 2 "Surface refinement" log.snappyHexMesh | grep windsor
    else
        echo "  ❌ Windsor NOT mentioned in snappyHexMesh log!"
    fi
    
    # Check final patch info
    echo ""
    echo "  Final patches created:"
    grep -A 20 "patches" log.snappyHexMesh | grep "windsor\|wall\|patch" | head -10
fi

echo ""
echo "Step 5: Checking mesh results"
echo "--------------------------------------------------------"

# Run checkMesh to see patches
checkMesh > log.checkMesh.debug 2>&1
echo "  Mesh boundary patches:"
grep -A 30 "boundary" log.checkMesh.debug | grep -B 1 -A 3 "windsor\|wall\|patch"

echo ""
echo "========================================================================="
echo "DIAGNOSIS SUMMARY"
echo "========================================================================="

# Provide diagnosis
echo "Common issues and solutions:"
echo ""

# Issue 1: STL not found
if [ ! -f "constant/triSurface/$WINDSOR_STL" ]; then
    echo "❌ ISSUE: Windsor STL file is missing"
    echo "   SOLUTION: Copy Windsor STL files to constant/triSurface/"
    echo "   Command: cp /path/to/windsor_*.stl constant/triSurface/"
    echo ""
fi

# Issue 2: Not in surfaceFeatureExtractDict
if [ -f "system/surfaceFeatureExtractDict" ]; then
    if ! grep -q "windsor" system/surfaceFeatureExtractDict; then
        echo "❌ ISSUE: Windsor not configured in surfaceFeatureExtractDict"
        echo "   SOLUTION: Add Windsor configuration to the file"
        echo "   See generated fix script: fix_windsor_mesh_config.sh"
        echo ""
    fi
fi

# Issue 3: Not in snappyHexMeshDict
if [ -f "system/snappyHexMeshDict" ]; then
    if ! grep -q "windsor.*\.stl" system/snappyHexMeshDict; then
        echo "❌ ISSUE: Windsor not properly configured in snappyHexMeshDict"
        echo "   SOLUTION: Update snappyHexMeshDict with Windsor geometry"
        echo "   See generated fix script: fix_windsor_mesh_config.sh"
        echo ""
    fi
fi

echo "========================================================================="
echo "Log files to check:"
echo "  - log.surfaceCheck (STL validity)"
echo "  - log.surfaceFeatureExtract (feature extraction)"
echo "  - log.snappyHexMesh (meshing process)"
echo "  - log.checkMesh.debug (final mesh info)"
echo "========================================================================="
