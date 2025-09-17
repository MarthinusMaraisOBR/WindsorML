#!/bin/bash

# Diagnostic script to check VTP file generation issues

echo "========================================================================"
echo "VTP FILES DIAGNOSTIC ANALYSIS"
echo "========================================================================"
echo ""

# Check what actually exists in each run directory
for i in {1..5}; do
    run_dir="run_$i"
    echo "📁 $run_dir Directory Analysis:"
    echo "----------------------------------------"
    
    if [ -d "$run_dir" ]; then
        echo "✅ Directory exists"
        
        # Check slices directory
        if [ -d "$run_dir/slices" ]; then
            slice_count=$(ls -1 "$run_dir/slices"/*.vtp 2>/dev/null | wc -l)
            if [ $slice_count -gt 0 ]; then
                echo "✅ Slices: $slice_count VTP files"
                echo "   Sample files: $(ls "$run_dir/slices" | head -3 | tr '\n' ' ')"
            else
                echo "❌ Slices: Directory exists but no VTP files"
                echo "   Contents: $(ls -la "$run_dir/slices" 2>/dev/null || echo 'empty')"
            fi
        else
            echo "❌ Slices: Directory does not exist"
        fi
        
        # Check boundary VTP
        if [ -f "$run_dir/boundary_$i.vtp" ]; then
            size=$(ls -lh "$run_dir/boundary_$i.vtp" | awk '{print $5}')
            echo "✅ Boundary: boundary_$i.vtp ($size)"
        else
            echo "❌ Boundary: boundary_$i.vtp missing"
        fi
        
        # Check other key files
        key_files=("ahmed_$i.stl" "force_mom_$i.csv" "force_summary_$i.csv" "geo_parameters_$i.csv")
        for file in "${key_files[@]}"; do
            if [ -f "$run_dir/$file" ]; then
                echo "✅ $file"
            else
                echo "❌ $file missing"
            fi
        done
        
        # Check log files for clues
        echo "📄 Log files present:"
        ls -1 "$run_dir"/log.* 2>/dev/null | sed 's|.*run_.*/||' | head -5
        
        # Check solution directory
        if [ -d "$run_dir/solution" ]; then
            echo "✅ Solution archived"
            if [ -d "$run_dir/solution"/* ]; then
                latest_time=$(ls "$run_dir/solution" | grep "^[0-9]" | sort -n | tail -1)
                if [ ! -z "$latest_time" ]; then
                    echo "   Latest time: $latest_time"
                    # Check what fields are available in the solution
                    if [ -d "$run_dir/solution/$latest_time" ]; then
                        echo "   Available fields: $(ls "$run_dir/solution/$latest_time" 2>/dev/null | grep -v uniform | head -5 | tr '\n' ' ')"
                    fi
                fi
            fi
        else
            echo "❌ No solution archived"
        fi
        
    else
        echo "❌ Directory does not exist"
    fi
    echo ""
done

echo "========================================================================"
echo "COMPARISON: Why did only Geometry 5 work?"
echo "========================================================================"

# Compare simulation convergence
echo "📊 Simulation Convergence Comparison:"
for i in {1..5}; do
    run_dir="run_$i"
    if [ -f "$run_dir/log.simpleFoam" ]; then
        # Count iterations
        iterations=$(grep "Time = " "$run_dir/log.simpleFoam" | wc -l)
        # Get final residuals
        final_residuals=$(tail -20 "$run_dir/log.simpleFoam" | grep "Solving for" | tail -3)
        echo "Geometry $i: $iterations iterations"
        
        # Check if simulation completed normally
        if grep -q "End" "$run_dir/log.simpleFoam"; then
            echo "  ✅ Simulation completed normally"
        else
            echo "  ⚠️  Simulation may not have completed normally"
        fi
    else
        echo "Geometry $i: No log.simpleFoam found"
    fi
done

echo ""
echo "📊 Time Step Analysis:"
for i in {1..5}; do
    run_dir="run_$i"
    if [ -d "$run_dir/solution" ]; then
        latest_time=$(ls "$run_dir/solution" | grep "^[0-9]" | sort -n | tail -1)
        echo "Geometry $i: Final time = $latest_time"
        
        # Check if required fields exist
        if [ -d "$run_dir/solution/$latest_time" ]; then
            required_fields=("p" "U" "nut")
            missing_fields=()
            for field in "${required_fields[@]}"; do
                if [ ! -f "$run_dir/solution/$latest_time/$field" ]; then
                    missing_fields+=($field)
                fi
            done
            
            if [ ${#missing_fields[@]} -eq 0 ]; then
                echo "  ✅ All basic fields present"
            else
                echo "  ❌ Missing fields: ${missing_fields[*]}"
            fi
            
            # Check for pressure coefficient fields
            pressure_coeff_fields=("static(p)_coeff" "total(p)_coeff")
            present_pressure_fields=()
            for field in "${pressure_coeff_fields[@]}"; do
                if [ -f "$run_dir/solution/$latest_time/$field" ]; then
                    present_pressure_fields+=($field)
                fi
            done
            
            if [ ${#present_pressure_fields[@]} -gt 0 ]; then
                echo "  ✅ Pressure coefficient fields: ${present_pressure_fields[*]}"
            else
                echo "  ❌ No pressure coefficient fields found"
            fi
        fi
    else
        echo "Geometry $i: No solution directory"
    fi
done

echo ""
echo "========================================================================"
echo "RECOMMENDATIONS:"
echo "========================================================================"
echo ""
echo "1. 🔍 Check specific log files for failed geometries:"
echo "   - Check run_1/log.cutting_planes_geom1 for VTP generation errors"
echo "   - Check run_1/log.boundary_vtp_geom1 for boundary VTP errors"
echo ""
echo "2. 🔄 Try re-running postprocessing manually for failed geometries:"
echo "   cd ~/OpenFOAM/run"
echo "   ./postprocessing 1  # For geometry 1"
echo "   ./postprocessing 2  # For geometry 2"
echo "   etc."
echo ""
echo "3. 📊 The force coefficients were extracted successfully, so simulations did complete"
echo "   The issue is likely in the VTP file generation step"
echo ""
echo "4. ✅ Geometry 5 worked perfectly as a reference - use it to compare"
echo ""
echo "5. 💡 Possible causes:"
echo "   - Different convergence times between geometries"
echo "   - Missing pressure coefficient fields in early geometries"
echo "   - Timing issues during parallel reconstruction"
echo ""
echo "6. 🎯 Priority: Check if basic CFD data is good (force coefficients look reasonable)"
echo "   VTP files are for visualization - the simulations themselves succeeded!"

echo ""
echo "========================================================================"
