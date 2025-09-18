#!/bin/bash

echo "========================================================================="
echo "Replacing ahmedGroup with windsor in boundary conditions"
echo "========================================================================="

# Function to update boundary conditions
update_bc_file() {
    local file=$1
    
    if [ ! -f "$file" ]; then
        echo "  ⚠️  File not found: $file"
        return
    fi
    
    echo "  Processing $file..."
    
    # Create backup
    if [ ! -f "${file}.orig_ahmed" ]; then
        cp "$file" "${file}.orig_ahmed"
        echo "    ✅ Created backup: ${file}.orig_ahmed"
    fi
    
    # Replace ahmedGroup with windsor
    sed -i 's/ahmedGroup/windsor/g' "$file"
    
    # Verify the change
    if grep -q "windsor" "$file"; then
        echo "    ✅ Successfully replaced ahmedGroup with windsor"
    else
        echo "    ⚠️  No windsor entry found after replacement"
    fi
}

echo ""
echo "Step 1: Updating boundary condition files in 0/ directory"
echo "--------------------------------------------------------"

# Update all files in 0/ directory
for file in 0/*; do
    if [ -f "$file" ] && [[ "$file" != *.orig* ]]; then
        update_bc_file "$file"
    fi
done

echo ""
echo "Step 2: Updating 0.orig/ directory (template for initialization)"
echo "--------------------------------------------------------"

# Also update 0.orig if it exists
if [ -d "0.orig" ]; then
    for file in 0.orig/*; do
        if [ -f "$file" ] && [[ "$file" != *.orig* ]]; then
            update_bc_file "$file"
        fi
    done
else
    echo "  ℹ️  0.orig directory not found (not critical)"
fi

echo ""
echo "Step 3: Fixing postprocessing scripts"
echo "--------------------------------------------------------"

# Fix postprocessing_windsor geometry range and OpenFOAM path
if [ -f "postprocessing_windsor" ]; then
    echo "  Updating postprocessing_windsor..."
    
    # Fix geometry range (450-500 to 1-50)
    sed -i 's/between 450 and 500/between 1 and 50/g' postprocessing_windsor
    sed -i 's/\[ "$GEOM_NUM" -lt 450 \]/\[ "$GEOM_NUM" -lt 1 \]/g' postprocessing_windsor
    sed -i 's/\[ "$GEOM_NUM" -gt 500 \]/\[ "$GEOM_NUM" -gt 50 \]/g' postprocessing_windsor
    
    # Fix OpenFOAM source path
    sed -i 's|/usr/lib/openfoam/openfoam2412/etc/bashrc|/home/g19user/OpenFOAM-v2412/etc/bashrc|g' postprocessing_windsor
    
    echo "    ✅ Updated geometry range to 1-50"
    echo "    ✅ Updated OpenFOAM source path"
fi

# Also fix postprocessing script if it exists
if [ -f "postprocessing" ]; then
    echo "  Updating postprocessing..."
    
    sed -i 's/between 450 and 500/between 1 and 50/g' postprocessing
    sed -i 's/\[ "$GEOM_NUM" -lt 450 \]/\[ "$GEOM_NUM" -lt 1 \]/g' postprocessing
    sed -i 's/\[ "$GEOM_NUM" -gt 500 \]/\[ "$GEOM_NUM" -gt 50 \]/g' postprocessing
    sed -i 's|/usr/lib/openfoam/openfoam2412/etc/bashrc|/home/g19user/OpenFOAM-v2412/etc/bashrc|g' postprocessing
    
    echo "    ✅ Updated postprocessing script"
fi

echo ""
echo "Step 4: Verification"
echo "--------------------------------------------------------"

# Check U file
echo "  Checking 0/U:"
if [ -f "0/U" ]; then
    if grep -q "windsor" "0/U"; then
        echo "    ✅ windsor patch found in U"
        grep -A 3 "windsor" "0/U" | head -4
    else
        echo "    ❌ windsor patch NOT found in U"
    fi
fi

# Check p file
echo ""
echo "  Checking 0/p:"
if [ -f "0/p" ]; then
    if grep -q "windsor" "0/p"; then
        echo "    ✅ windsor patch found in p"
    else
        echo "    ❌ windsor patch NOT found in p"
    fi
fi

# Check k file
echo ""
echo "  Checking 0/k:"
if [ -f "0/k" ]; then
    if grep -q "windsor" "0/k"; then
        echo "    ✅ windsor patch found in k"
    else
        echo "    ❌ windsor patch NOT found in k"
    fi
fi

# Check postprocessing range
echo ""
echo "  Checking postprocessing geometry range:"
if [ -f "postprocessing_windsor" ]; then
    if grep -q "between 1 and 50" postprocessing_windsor; then
        echo "    ✅ Postprocessing range updated to 1-50"
    else
        echo "    ❌ Postprocessing range not updated"
        grep "between.*and" postprocessing_windsor | head -1
    fi
fi

echo ""
echo "========================================================================="
echo "Summary and Next Steps"
echo "========================================================================="
echo ""
echo "✅ All ahmedGroup references should now be replaced with windsor"
echo "✅ Postprocessing scripts updated to accept geometries 1-50"
echo "✅ OpenFOAM source path corrected"
echo ""
echo "To continue processing:"
echo ""
echo "1. Resume from geometry 46:"
echo "   for i in {46..50}; do ./runSingleGeometry \$i; done"
echo ""
echo "2. Re-run failed geometry 45:"
echo "   ./runSingleGeometry 45"
echo ""
echo "3. Re-run postprocessing for already completed geometries:"
echo "   for i in {1..44}; do ./postprocessing_windsor \$i; done"
echo ""
echo "4. Check results:"
echo "   ls -la /mnt/windows/WINDSOR_RUNS/"
echo ""
echo "========================================================================="

# Create a quick test script
cat > test_windsor_bc.sh << 'EOF'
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
EOF

chmod +x test_windsor_bc.sh
echo "Created test_windsor_bc.sh for quick verification"
