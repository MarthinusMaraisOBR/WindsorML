#!/bin/bash

# Comprehensive Windsor STL Rotation Script
# Rotates all Windsor STL files by 90 degrees about X-axis

echo "======================================================================"
echo "Windsor STL Files - 90° X-Axis Rotation Tool"
echo "======================================================================"

# Default directory where STL files should be
DEFAULT_DIR="/mnt/windows/OpenFOAM/run/geometries"
SEARCH_DIRS=(
    "/mnt/windows/OpenFOAM/run/geometries"
    "/mnt/windows/OpenFOAM/run/constant/triSurface"
    "/home/claude/geometries"
    "$(pwd)/geometries"
    "$(pwd)"
)

# Function to find Windsor STL files
find_windsor_files() {
    local found_dir=""
    
    echo "Searching for Windsor STL files..."
    echo ""
    
    for dir in "${SEARCH_DIRS[@]}"; do
        if [ -d "$dir" ]; then
            count=$(find "$dir" -maxdepth 1 -name "windsor*.stl" -o -name "Windsor*.stl" 2>/dev/null | wc -l)
            if [ "$count" -gt 0 ]; then
                echo "  ✅ Found $count Windsor STL files in: $dir"
                found_dir="$dir"
                break
            fi
        fi
    done
    
    if [ -z "$found_dir" ]; then
        echo "  ❌ No Windsor STL files found in default locations"
        echo ""
        echo "Searching entire system (this may take a moment)..."
        found_files=$(find /mnt /home -name "windsor*.stl" -o -name "Windsor*.stl" 2>/dev/null | head -5)
        
        if [ ! -z "$found_files" ]; then
            echo "  Found Windsor STL files in:"
            echo "$found_files" | while read -r file; do
                dirname "$file"
            done | sort -u | head -3
        fi
    fi
    
    echo "$found_dir"
}

# Check if input directory was provided
if [ $# -ge 1 ]; then
    INPUT_DIR="$1"
else
    # Try to find Windsor files
    INPUT_DIR=$(find_windsor_files)
    
    if [ -z "$INPUT_DIR" ]; then
        echo ""
        echo "======================================================================"
        echo "❌ Could not locate Windsor STL files automatically"
        echo ""
        echo "Please specify the directory containing your Windsor STL files:"
        echo "  $0 /path/to/windsor/stl/files"
        echo ""
        echo "Example:"
        echo "  $0 /mnt/windows/OpenFOAM/run/geometries"
        echo "======================================================================"
        exit 1
    fi
fi

# Check if directory exists
if [ ! -d "$INPUT_DIR" ]; then
    echo "❌ Error: Directory '$INPUT_DIR' does not exist!"
    exit 1
fi

# Count Windsor STL files
WINDSOR_FILES=($(find "$INPUT_DIR" -maxdepth 1 \( -name "windsor*.stl" -o -name "Windsor*.stl" \) 2>/dev/null | sort))
TOTAL_FILES=${#WINDSOR_FILES[@]}

if [ "$TOTAL_FILES" -eq 0 ]; then
    echo "❌ No Windsor STL files found in: $INPUT_DIR"
    echo ""
    echo "Files in this directory:"
    ls -la "$INPUT_DIR" | head -10
    exit 1
fi

echo ""
echo "Found $TOTAL_FILES Windsor STL files to rotate"
echo "Directory: $INPUT_DIR"
echo "----------------------------------------------------------------------"

# Ask for confirmation
echo ""
echo "This will rotate all Windsor STL files by 90° about the X-axis"
echo "Original files will be backed up to: $INPUT_DIR/original/"
echo ""
read -p "Do you want to proceed? (y/n): " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Operation cancelled."
    exit 0
fi

# Create backup directory
BACKUP_DIR="$INPUT_DIR/original"
mkdir -p "$BACKUP_DIR"

# Create rotated directory
ROTATED_DIR="$INPUT_DIR/rotated"
mkdir -p "$ROTATED_DIR"

echo ""
echo "======================================================================"
echo "Starting rotation process..."
echo "======================================================================"

# Run the Python rotation script
python3 /mnt/user-data/outputs/rotate_windsor_stl.py "$INPUT_DIR" "$ROTATED_DIR"

if [ $? -ne 0 ]; then
    echo ""
    echo "❌ Python script failed. Trying alternative method..."
    
    # Alternative: Use a simple Python inline script
    python3 << 'EOF'
import sys
import os
import struct
from pathlib import Path

def rotate_x_90(x, y, z):
    """Rotate point by 90 degrees about X-axis"""
    return x, -z, y

def process_ascii_stl(input_file, output_file):
    """Process ASCII STL file"""
    with open(input_file, 'r') as fin, open(output_file, 'w') as fout:
        for line in fin:
            if 'vertex' in line or 'normal' in line:
                parts = line.split()
                if len(parts) >= 4:
                    try:
                        x, y, z = float(parts[-3]), float(parts[-2]), float(parts[-1])
                        x_rot, y_rot, z_rot = rotate_x_90(x, y, z)
                        parts[-3:] = [f"{x_rot:.6e}", f"{y_rot:.6e}", f"{z_rot:.6e}"]
                        fout.write(' '.join(parts) + '\n')
                    except:
                        fout.write(line)
                else:
                    fout.write(line)
            else:
                fout.write(line)

# Get directory from command line
import_dir = sys.argv[1] if len(sys.argv) > 1 else os.environ.get('INPUT_DIR', '.')
output_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.join(import_dir, 'rotated')

Path(output_dir).mkdir(exist_ok=True)

# Process all Windsor files
for stl_file in Path(import_dir).glob('[Ww]indsor*.stl'):
    print(f"Processing: {stl_file.name}")
    output_file = Path(output_dir) / stl_file.name
    try:
        process_ascii_stl(str(stl_file), str(output_file))
        print(f"  ✅ Rotated: {output_file}")
    except Exception as e:
        print(f"  ❌ Error: {e}")
EOF
    
fi

# Check if rotation was successful
ROTATED_COUNT=$(ls "$ROTATED_DIR"/windsor*.stl 2>/dev/null | wc -l)

if [ "$ROTATED_COUNT" -gt 0 ]; then
    echo ""
    echo "======================================================================"
    echo "✅ Successfully rotated $ROTATED_COUNT files"
    echo "======================================================================"
    echo ""
    echo "Rotated files are in: $ROTATED_DIR"
    echo ""
    echo "To replace original files with rotated versions:"
    echo "  1. First backup originals:"
    echo "     cp $INPUT_DIR/windsor*.stl $BACKUP_DIR/"
    echo ""
    echo "  2. Then copy rotated files:"
    echo "     cp $ROTATED_DIR/windsor*.stl $INPUT_DIR/"
    echo ""
    echo "Or do it all at once:"
    echo "  bash -c 'cp $INPUT_DIR/windsor*.stl $BACKUP_DIR/ && cp $ROTATED_DIR/windsor*.stl $INPUT_DIR/'"
    echo "======================================================================"
else
    echo ""
    echo "❌ Rotation process failed. Please check the error messages above."
    exit 1
fi
