#!/bin/bash
# VTP Generation Diagnostic and Fix Script for OpenFOAM on WSL
# This script diagnoses and fixes common VTP file generation issues

cd ${0%/*} || exit 1

echo "========================================================================"
echo "OpenFOAM VTP Generation Diagnostic and Fix Tool"
echo "========================================================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${GREEN}  ✅ $1${NC}"; }
log_warn() { echo -e "${YELLOW}  ⚠️  $1${NC}"; }
log_error() { echo -e "${RED}  ❌ $1${NC}"; }
log_step() { echo -e "${BLUE}$1${NC}"; }

# Step 1: Environment and File System Check
echo ""
log_step "Step 1: Environment and File System Diagnostic"

# Check OpenFOAM environment
if [ -z "$WM_PROJECT" ]; then
    log_error "OpenFOAM environment not loaded"
    exit 1
fi
log_info "OpenFOAM: $WM_PROJECT $WM_PROJECT_VERSION"

# Check if we're on WSL
if grep -q Microsoft /proc/version 2>/dev/null; then
    log_warn "Detected WSL environment - applying WSL-specific fixes"
    WSL_MODE=true
else
    log_info "Native Linux environment detected"
    WSL_MODE=false
fi

# Check current directory and files
log_info "Working directory: $(pwd)"

# Verify case structure
REQUIRED_DIRS=("constant" "system" "0.org")
for dir in "${REQUIRED_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        log_info "Found directory: $dir"
    else
        log_error "Missing required directory: $dir"
        exit 1
    fi
done

# Step 2: Check for existing solution data
echo ""
log_step "Step 2: Solution Data Analysis"

# Find available time directories
AVAILABLE_TIMES=$(ls -1 | grep "^[0-9]" | sort -n)
LATEST_TIME=$(echo "$AVAILABLE_TIMES" | tail -1)

if [ -z "$LATEST_TIME" ]; then
    # Check processor directories
    if [ -d "processor0" ]; then
        PROC_TIMES=$(ls processor0/ | grep "^[0-9]" | sort -n)
        LATEST_PROC_TIME=$(echo "$PROC_TIMES" | tail -1)
        log_info "Found processor times: $PROC_TIMES"
        log_info "Latest processor time: $LATEST_PROC_TIME"
        
        if [ ! -z "$LATEST_PROC_TIME" ]; then
            log_step "  Reconstructing parallel case..."
            reconstructPar -time $LATEST_PROC_TIME > log.reconstructPar_diagnostic 2>&1
            if [ $? -eq 0 ]; then
                LATEST_TIME=$LATEST_PROC_TIME
                log_info "Successfully reconstructed time $LATEST_TIME"
            else
                log_error "Reconstruction failed - check log.reconstructPar_diagnostic"
                exit 1
            fi
        fi
    else
        log_error "No time directories found and no processor directories"
        exit 1
    fi
else
    log_info "Available times: $AVAILABLE_TIMES"
    log_info "Latest time: $LATEST_TIME"
fi

# Check fields in latest time
if [ -d "$LATEST_TIME" ]; then
    AVAILABLE_FIELDS=$(ls -1 "$LATEST_TIME" | grep -v uniform | grep -v phi)
    log_info "Available fields in time $LATEST_TIME:"
    for field in $AVAILABLE_FIELDS; do
        echo "    - $field"
    done
    
    # Check for required fields
    REQUIRED_FIELDS=("p" "U")
    for field in "${REQUIRED_FIELDS[@]}"; do
        if [ -f "$LATEST_TIME/$field" ]; then
            log_info "Required field found: $field"
        else
            log_error "Missing required field: $field"
        fi
    done
else
    log_error "Time directory $LATEST_TIME does not exist"
    exit 1
fi

# Step 3: Test VTP generation with enhanced debugging
echo ""
log_step "Step 3: Testing VTP Generation with Enhanced Debugging"

# Clean any existing postProcessing
if [ -d "postProcessing" ]; then
    log_step "  Cleaning existing postProcessing directory..."
    rm -rf postProcessing
fi

# Test 1: Simple cutting plane test
echo ""
log_step "  Test 1: Simple cutting plane generation"

# Create a minimal cutting plane configuration
cat > system/testCuttingPlane << 'EOF'
/*--------------------------------*- C++ -*----------------------------------*\
| =========                 |                                                 |
| \\      /  F ield         | OpenFOAM: The Open Source CFD Toolbox           |
|  \\    /   O peration     | Version:  v2412                                 |
|   \\  /    A nd           | Website:  www.openfoam.com                      |
|    \\/     M anipulation  |                                                 |
\*---------------------------------------------------------------------------*/
FoamFile
{
    version     2.0;
    format      ascii;
    class       dictionary;
    object      testCuttingPlane;
}
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

testCuttingPlane
{
    type            surfaces;
    libs            (sampling);
    writeControl    timeStep;
    writeInterval   1;
    
    surfaceFormat   vtp;
    
    // Enhanced format options for WSL compatibility
    formatOptions
    {
        vtp
        {
            format          ascii;
            precision       6;
            writePointData  true;
        }
    }
    
    fields          (p U);
    
    interpolationScheme cellPoint;
    
    surfaces
    (
        testPlane
        {
            type            cuttingPlane;
            planeType       pointAndNormal;
            pointAndNormalDict
            {
                point   (0 0 0);
                normal  (1 0 0);
            }
            interpolate     true;
        }
    );
}

// ************************************************************************* //
EOF

echo "  🔄 Running test cutting plane generation..."
echo "  Command: postProcess -func testCuttingPlane -time $LATEST_TIME"

# Run with detailed output and timing
timeout 30 postProcess -func testCuttingPlane -time $LATEST_TIME > log.test_cutting_plane 2>&1
TEST_STATUS=$?

echo "  📊 Command exit status: $TEST_STATUS"

# WSL-specific filesystem sync
if [ "$WSL_MODE" = true ]; then
    echo "  🔄 Applying WSL filesystem sync..."
    sync
    sleep 2
fi

# Check results with detailed analysis
echo "  🔍 Analyzing results..."

if [ -d "postProcessing" ]; then
    log_info "postProcessing directory created"
    
    # List all contents
    echo "  📁 Contents of postProcessing:"
    find postProcessing -type f 2>/dev/null | head -10
    
    # Look for VTP files specifically
    VTP_FILES=$(find postProcessing -name "*.vtp" 2>/dev/null)
    VTP_COUNT=$(echo "$VTP_FILES" | grep -v '^$' | wc -l)
    
    if [ $VTP_COUNT -gt 0 ]; then
        log_info "SUCCESS: Found $VTP_COUNT VTP files"
        echo "  📊 VTP files:"
        for vtp in $VTP_FILES; do
            file_size=$(ls -lh "$vtp" | awk '{print $5}')
            echo "    - $vtp ($file_size)"
        done
        VTP_GENERATION_WORKS=true
    else
        log_error "No VTP files found in postProcessing"
        echo "  📄 Alternative file formats found:"
        find postProcessing -type f 2>/dev/null | grep -v '\.vtp$' | head -5
        VTP_GENERATION_WORKS=false
    fi
else
    log_error "postProcessing directory not created"
    echo "  📄 Check log file:"
    tail -10 log.test_cutting_plane
    VTP_GENERATION_WORKS=false
fi

# Test 2: Alternative format test if VTP failed
if [ "$VTP_GENERATION_WORKS" = false ]; then
    echo ""
    log_step "  Test 2: Testing alternative surface formats"
    
    # Clean postProcessing
    rm -rf postProcessing
    
    # Create VTK format test (legacy format that's more reliable)
    cat > system/testVTK << 'EOF'
/*--------------------------------*- C++ -*----------------------------------*\
FoamFile
{
    version     2.0;
    format      ascii;
    class       dictionary;
    object      testVTK;
}
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

testVTK
{
    type            surfaces;
    libs            (sampling);
    writeControl    timeStep;
    writeInterval   1;
    
    surfaceFormat   vtk;
    
    fields          (p U);
    
    interpolationScheme cellPoint;
    
    surfaces
    (
        testPlane
        {
            type            cuttingPlane;
            planeType       pointAndNormal;
            pointAndNormalDict
            {
                point   (0 0 0);
                normal  (1 0 0);
            }
            interpolate     true;
        }
    );
}
EOF
    
    echo "  🔄 Testing VTK format generation..."
    postProcess -func testVTK -time $LATEST_TIME > log.test_vtk 2>&1
    
    if [ "$WSL_MODE" = true ]; then
        sync
        sleep 1
    fi
    
    VTK_FILES=$(find postProcessing -name "*.vtk" 2>/dev/null)
    if [ ! -z "$VTK_FILES" ]; then
        log_info "VTK format works - VTP format may be corrupted"
        VTK_WORKS=true
    else
        log_error "Both VTP and VTK formats failed"
        VTK_WORKS=false
    fi
fi

# Step 4: Analyze your existing configuration
echo ""
log_step "Step 4: Analyzing Existing Configuration"

# Check your cuttingPlane file
if [ -f "system/cuttingPlane" ]; then
    log_info "Found system/cuttingPlane file"
    
    # Check surfaceFormat setting
    SURFACE_FORMAT=$(grep "surfaceFormat" system/cuttingPlane | awk '{print $2}' | sed 's/;//')
    log_info "Current surfaceFormat: $SURFACE_FORMAT"
    
    # Check if formatOptions exist
    if grep -q "formatOptions" system/cuttingPlane; then
        log_info "formatOptions found in cuttingPlane"
    else
        log_warn "No formatOptions found - may need to add WSL-specific options"
    fi
    
    # Count surfaces defined
    SURFACE_COUNT=$(grep -c "type.*cuttingPlane" system/cuttingPlane)
    log_info "Number of cutting planes defined: $SURFACE_COUNT"
else
    log_error "system/cuttingPlane file not found"
fi

# Step 5: Generate fixes based on findings
echo ""
log_step "Step 5: Generating Fixes"

if [ "$VTP_GENERATION_WORKS" = false ]; then
    echo ""
    log_step "🔧 FIXES NEEDED:"
    
    if [ "$WSL_MODE" = true ]; then
        echo ""
        echo "WSL-Specific Fixes:"
        echo "=================="
        
        # Fix 1: Enhanced cuttingPlane configuration for WSL
        log_step "Fix 1: Creating WSL-optimized cuttingPlane configuration"
        
        cp system/cuttingPlane system/cuttingPlane.backup
        
        # Create enhanced version with WSL-specific options
        cat > system/cuttingPlane_wsl_fixed << 'EOF'
/*--------------------------------*- C++ -*----------------------------------*\
| =========                 |                                                 |
| \\      /  F ield         | OpenFOAM: The Open Source CFD Toolbox           |
|  \\    /   O peration     | Version:  v2412                                 |
|   \\  /    A nd           | Website:  www.openfoam.com                      |
|    \\/     M anipulation  |                                                 |
\*---------------------------------------------------------------------------*/
FoamFile
{
    version     2.0;
    format      ascii;
    class       dictionary;
    object      cuttingPlane;
}
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

cuttingPlane
{
    type            surfaces;
    libs            (sampling);
    writeControl    timeStep;
    writeInterval   1;
    
    // WSL-optimized surface format
    surfaceFormat   vtp;
    
    // Enhanced format options for WSL compatibility
    formatOptions
    {
        vtp
        {
            format          ascii;     // ASCII format for better WSL compatibility
            precision       10;        // Higher precision
            writePointData  true;      // Ensure point data is written
        }
    }
    
    fields          (p U nut static(p)_coeff total(p)_coeff);
    
    interpolationScheme cellPoint;
    
    surfaces
    (
        // X-direction slices
        slice_xneg1300 { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-1.3 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg1200 { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-1.2 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg1100 { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-1.1 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg1000 { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-1.0 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg900  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.9 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg800  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.8 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg700  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.7 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg600  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.6 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg500  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.5 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg400  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.4 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg300  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.3 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg200  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.2 0 0); normal (1 0 0); } interpolate true; }
        slice_xneg100  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (-0.1 0 0); normal (1 0 0); } interpolate true; }
        slice_x0       { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0.0 0 0); normal (1 0 0); } interpolate true; }
        slice_x100     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0.1 0 0); normal (1 0 0); } interpolate true; }
        slice_x200     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0.2 0 0); normal (1 0 0); } interpolate true; }
        slice_x300     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0.3 0 0); normal (1 0 0); } interpolate true; }
        slice_x400     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0.4 0 0); normal (1 0 0); } interpolate true; }
        slice_x500     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0.5 0 0); normal (1 0 0); } interpolate true; }
        slice_x600     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0.6 0 0); normal (1 0 0); } interpolate true; }
        slice_x800     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0.8 0 0); normal (1 0 0); } interpolate true; }
        
        // Y-direction slices
        slice_yneg400  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 -0.4 0); normal (0 1 0); } interpolate true; }
        slice_yneg300  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 -0.3 0); normal (0 1 0); } interpolate true; }
        slice_yneg200  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 -0.2 0); normal (0 1 0); } interpolate true; }
        slice_yneg100  { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 -0.1 0); normal (0 1 0); } interpolate true; }
        slice_y0       { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0.0 0); normal (0 1 0); } interpolate true; }
        slice_y100     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0.1 0); normal (0 1 0); } interpolate true; }
        slice_y200     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0.2 0); normal (0 1 0); } interpolate true; }
        slice_y300     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0.3 0); normal (0 1 0); } interpolate true; }
        slice_y400     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0.4 0); normal (0 1 0); } interpolate true; }
        
        // Z-direction slices
        slice_z0       { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0 0.0); normal (0 0 1); } interpolate true; }
        slice_z100     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0 0.1); normal (0 0 1); } interpolate true; }
        slice_z200     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0 0.2); normal (0 0 1); } interpolate true; }
        slice_z300     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0 0.3); normal (0 0 1); } interpolate true; }
        slice_z400     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0 0.4); normal (0 0 1); } interpolate true; }
        slice_z500     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0 0.5); normal (0 0 1); } interpolate true; }
        slice_z600     { type cuttingPlane; planeType pointAndNormal; pointAndNormalDict { point (0 0 0.6); normal (0 0 1); } interpolate true; }
    );
}

// ************************************************************************* //
EOF
        
        log_info "Created system/cuttingPlane_wsl_fixed with WSL optimizations"
        
        # Fix 2: Enhanced postprocessing script for WSL
        log_step "Fix 2: Creating WSL-optimized postprocessing commands"
        
        cat > postprocess_wsl_fixed.sh << 'EOF'
#!/bin/bash
# WSL-Optimized VTP Generation Script

# Enhanced error handling and filesystem sync for WSL
set -e

GEOM_NUM=${1:-1}
TIME_DIR=${2:-$(ls -1 | grep "^[0-9]" | sort -n | tail -1)}

echo "🎯 WSL-Optimized VTP Generation for Geometry $GEOM_NUM at time $TIME_DIR"

# Step 1: Ensure filesystem sync
echo "  🔄 Syncing filesystem..."
sync
sleep 1

# Step 2: Clean with filesystem sync
echo "  🧹 Cleaning postProcessing directories..."
rm -rf postProcessing
sync
sleep 1

# Step 3: Generate cutting planes with enhanced monitoring
echo "  ✂️  Generating cutting planes..."
echo "    Command: postProcess -func cuttingPlane_wsl_fixed -time $TIME_DIR"

# Run with timeout and detailed monitoring
timeout 60 postProcess -func cuttingPlane_wsl_fixed -time $TIME_DIR 2>&1 | tee log.cutting_planes_wsl_$GEOM_NUM

# Step 4: Enhanced filesystem sync for WSL
echo "  🔄 Enhanced WSL filesystem sync..."
sync
sleep 3  # Longer delay for WSL

# Step 5: Verify with multiple checks
echo "  🔍 Verifying VTP generation..."

# Check 1: Directory existence
if [ ! -d "postProcessing" ]; then
    echo "    ❌ postProcessing directory not created"
    exit 1
fi

# Check 2: Wait for files with timeout
echo "    ⏳ Waiting for VTP files (up to 10 seconds)..."
for i in {1..10}; do
    VTP_COUNT=$(find postProcessing -name "*.vtp" 2>/dev/null | wc -l)
    if [ $VTP_COUNT -gt 0 ]; then
        echo "    ✅ Found $VTP_COUNT VTP files after ${i} seconds"
        break
    fi
    sleep 1
done

# Check 3: Final verification
VTP_FILES=$(find postProcessing -name "*.vtp" 2>/dev/null)
if [ ! -z "$VTP_FILES" ]; then
    echo "    🎉 SUCCESS: VTP files generated"
    echo "    📊 Files:"
    for vtp in $VTP_FILES; do
        echo "      - $(basename $vtp)"
    done
    
    # Copy to run directory with enhanced verification
    mkdir -p run_$GEOM_NUM/slices
    for vtp in $VTP_FILES; do
        cp "$vtp" "run_$GEOM_NUM/slices/"
        if [ $? -eq 0 ]; then
            echo "    ✅ Copied $(basename $vtp)"
        else
            echo "    ❌ Failed to copy $(basename $vtp)"
        fi
    done
    
    # Final verification
    COPIED_COUNT=$(ls -1 run_$GEOM_NUM/slices/*.vtp 2>/dev/null | wc -l)
    echo "    📊 Final count: $COPIED_COUNT VTP files in run_$GEOM_NUM/slices/"
    
    if [ $COPIED_COUNT -eq 0 ]; then
        echo "    ❌ CRITICAL: No files were successfully copied!"
        exit 1
    else
        echo "    🎉 SUCCESS: VTP generation and copying completed"
    fi
else
    echo "    ❌ No VTP files found after generation"
    echo "    🔍 Contents of postProcessing:"
    find postProcessing -type f 2>/dev/null | head -10
    exit 1
fi
EOF
        
        chmod +x postprocess_wsl_fixed.sh
        log_info "Created postprocess_wsl_fixed.sh with WSL optimizations"
    fi
    
    # General fixes regardless of platform
    echo ""
    echo "General Fixes:"
    echo "=============="
    
    # Fix 3: Alternative format configuration
    if [ "$VTK_WORKS" = true ]; then
        log_step "Fix 3: Using VTK format as fallback"
        
        sed 's/surfaceFormat.*vtp;/surfaceFormat vtk;/' system/cuttingPlane > system/cuttingPlane_vtk_fallback
        log_info "Created system/cuttingPlane_vtk_fallback using VTK format"
    fi
    
    # Fix 4: Manual verification command
    log_step "Fix 4: Manual testing command"
    
    echo ""
    echo "Manual Testing Commands:"
    echo "======================="
    echo ""
    echo "# Test 1: Basic VTP generation"
    echo "rm -rf postProcessing && postProcess -func testCuttingPlane -time $LATEST_TIME && find postProcessing -name '*.vtp'"
    echo ""
    echo "# Test 2: With WSL-optimized configuration (if created)"
    echo "rm -rf postProcessing && postProcess -func cuttingPlane_wsl_fixed -time $LATEST_TIME && sleep 3 && find postProcessing -name '*.vtp'"
    echo ""
    echo "# Test 3: VTK fallback"
    echo "rm -rf postProcessing && postProcess -func cuttingPlane_vtk_fallback -time $LATEST_TIME && find postProcessing -name '*.vtk'"
    echo ""
    
else
    echo ""
    log_info "🎉 VTP generation is working correctly!"
    echo ""
    echo "Recommendations:"
    echo "==============="
    echo "1. Your OpenFOAM VTP generation is functional"
    echo "2. The issue may be in your automation scripts"
    echo "3. Check for race conditions in file copying"
    echo "4. Ensure adequate delays after postProcess commands"
    echo "5. Verify directory permissions and cleanup timing"
fi

# Step 6: System information for debugging
echo ""
log_step "Step 6: System Information for Debugging"

echo "System Details:"
echo "  OS: $(uname -a)"
echo "  OpenFOAM: $WM_PROJECT $WM_PROJECT_VERSION"
echo "  Working Dir: $(pwd)"
echo "  User: $(whoami)"
echo "  Filesystem: $(df -T . | tail -1 | awk '{print $2}')"

if [ "$WSL_MODE" = true ]; then
    echo "  WSL Version: $(grep Microsoft /proc/version)"
    echo "  Windows Host: $(cmd.exe /c ver 2>/dev/null | tr -d '\r' || echo 'Not accessible')"
fi

# Cleanup test files
rm -f system/testCuttingPlane system/testVTK
rm -rf postProcessing

echo ""
echo "========================================================================"
echo "DIAGNOSTIC COMPLETE"
echo "========================================================================"

if [ "$VTP_GENERATION_WORKS" = false ]; then
    echo "❌ RESULT: VTP generation is NOT working"
    echo ""
    echo "NEXT STEPS:"
    echo "1. Use the WSL-optimized configurations created above"
    echo "2. Try the manual testing commands provided"
    echo "3. Consider using VTK format as a fallback"
    echo "4. Check OpenFOAM installation if all formats fail"
else
    echo "✅ RESULT: VTP generation is working"
    echo ""
    echo "NEXT STEPS:"
    echo "1. Review your automation scripts for race conditions"
    echo "2. Add adequate delays after postProcess commands"
    echo "3. Implement better file verification in your scripts"
fi

echo "========================================================================"
