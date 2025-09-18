#!/usr/bin/env python3
"""Rotate Windsor STL files by 90 degrees about X-axis"""

import os
import sys
from pathlib import Path

def rotate_x_90(point):
    """Rotate a point by 90 degrees about X-axis"""
    x, y, z = point
    return [x, -z, y]

def process_stl_file(input_path, output_path):
    """Process and rotate an STL file"""
    print(f"Processing: {input_path.name}")
    
    try:
        with open(input_path, 'r') as infile:
            lines = infile.readlines()
        
        output_lines = []
        for line in lines:
            line_lower = line.strip().lower()
            
            if line_lower.startswith('facet normal') or line_lower.startswith('vertex'):
                parts = line.split()
                if len(parts) >= 4:
                    try:
                        # Extract the last 3 values (x, y, z)
                        x = float(parts[-3])
                        y = float(parts[-2]) 
                        z = float(parts[-1])
                        
                        # Rotate the coordinates
                        x_rot, y_rot, z_rot = rotate_x_90([x, y, z])
                        
                        # Reconstruct the line
                        prefix = ' '.join(parts[:-3])
                        output_line = f"  {prefix} {x_rot:.6e} {y_rot:.6e} {z_rot:.6e}\n"
                        output_lines.append(output_line)
                    except ValueError:
                        output_lines.append(line)
                else:
                    output_lines.append(line)
            else:
                output_lines.append(line)
        
        # Write the rotated file
        with open(output_path, 'w') as outfile:
            outfile.writelines(output_lines)
        
        print(f"  ✅ Rotated successfully")
        return True
        
    except Exception as e:
        print(f"  ❌ Error: {str(e)}")
        return False

# Main execution
if __name__ == "__main__":
    # Get directory from arguments or use current directory
    if len(sys.argv) > 1:
        geom_dir = Path(sys.argv[1])
    else:
        geom_dir = Path("./geometries")
    
    if not geom_dir.exists():
        print(f"Error: Directory {geom_dir} does not exist!")
        sys.exit(1)
    
    # Create output directory
    rotated_dir = geom_dir / "rotated"
    rotated_dir.mkdir(exist_ok=True)
    
    # Find all windsor STL files
    windsor_files = sorted(geom_dir.glob("windsor*.stl"))
    
    if not windsor_files:
        print(f"No windsor*.stl files found in {geom_dir}")
        sys.exit(1)
    
    print(f"\nFound {len(windsor_files)} Windsor STL files to rotate")
    print(f"Input directory: {geom_dir}")
    print(f"Output directory: {rotated_dir}")
    print("-" * 60)
    
    success_count = 0
    for i, stl_file in enumerate(windsor_files, 1):
        print(f"\n[{i}/{len(windsor_files)}] ", end="")
        output_file = rotated_dir / stl_file.name
        if process_stl_file(stl_file, output_file):
            success_count += 1
    
    print(f"\n{'='*60}")
    print(f"✅ Successfully rotated {success_count}/{len(windsor_files)} files")
    print(f"Rotated files saved in: {rotated_dir}")
    print(f"\nTo replace originals with rotated versions:")
    print(f"  cp {geom_dir}/windsor*.stl {geom_dir}/original_backup/")
    print(f"  cp {rotated_dir}/windsor*.stl {geom_dir}/")
    print(f"{'='*60}")
