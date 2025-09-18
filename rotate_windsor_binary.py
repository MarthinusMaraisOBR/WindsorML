#!/usr/bin/env python3
"""Rotate Windsor STL files by 90 degrees about X-axis - handles both ASCII and Binary STL"""

import os
import sys
import struct
from pathlib import Path

def is_binary_stl(filename):
    """Check if STL file is binary or ASCII"""
    with open(filename, 'rb') as f:
        # Read first 80 bytes (header)
        header = f.read(80)
        if len(header) < 80:
            return False
        
        # Check if it starts with 'solid' (might still be binary)
        if header[:5].lower() == b'solid':
            # Read the rest to check if it's actually ASCII
            f.seek(0)
            try:
                content = f.read(500).decode('utf-8')
                if 'facet normal' in content or 'vertex' in content:
                    return False  # It's ASCII
            except:
                pass
        
        # Check binary format structure
        f.seek(80)
        try:
            num_triangles = struct.unpack('I', f.read(4))[0]
            # Binary STL file size = 80 (header) + 4 (count) + 50 * num_triangles
            expected_size = 84 + (50 * num_triangles)
            actual_size = os.path.getsize(filename)
            # Allow some tolerance
            return abs(actual_size - expected_size) < 100
        except:
            return True  # Assume binary if we can't read

def rotate_x_90(point):
    """Rotate a point by 90 degrees about X-axis"""
    x, y, z = point
    return [x, -z, y]

def process_binary_stl(input_path, output_path):
    """Process and rotate a binary STL file"""
    with open(input_path, 'rb') as f:
        # Read header (80 bytes)
        header = f.read(80)
        
        # Read number of triangles
        num_triangles_bytes = f.read(4)
        if len(num_triangles_bytes) < 4:
            raise ValueError("Invalid binary STL file")
        
        num_triangles = struct.unpack('I', num_triangles_bytes)[0]
        
        # Process all triangles
        rotated_triangles = []
        
        for i in range(num_triangles):
            # Read normal vector (3 floats = 12 bytes)
            normal_data = f.read(12)
            if len(normal_data) < 12:
                break
            normal = struct.unpack('fff', normal_data)
            
            # Read 3 vertices (3 vertices * 3 floats * 4 bytes = 36 bytes)
            vertices = []
            for j in range(3):
                vertex_data = f.read(12)
                if len(vertex_data) < 12:
                    break
                vertex = struct.unpack('fff', vertex_data)
                vertices.append(vertex)
            
            # Read attribute byte count (2 bytes)
            attr_data = f.read(2)
            if len(attr_data) < 2:
                break
            attr_count = struct.unpack('H', attr_data)[0]
            
            # Rotate normal and vertices
            rotated_normal = rotate_x_90(normal)
            rotated_vertices = [rotate_x_90(v) for v in vertices]
            
            rotated_triangles.append({
                'normal': rotated_normal,
                'vertices': rotated_vertices,
                'attr': attr_count
            })
    
    # Write rotated binary STL
    with open(output_path, 'wb') as f:
        # Write header
        f.write(header)
        
        # Write number of triangles
        f.write(struct.pack('I', len(rotated_triangles)))
        
        # Write triangles
        for triangle in rotated_triangles:
            # Write normal
            f.write(struct.pack('fff', *triangle['normal']))
            
            # Write vertices
            for vertex in triangle['vertices']:
                f.write(struct.pack('fff', *vertex))
            
            # Write attribute count
            f.write(struct.pack('H', triangle['attr']))
    
    return True

def process_ascii_stl(input_path, output_path):
    """Process and rotate an ASCII STL file"""
    with open(input_path, 'r', encoding='utf-8', errors='ignore') as infile:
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
                    
                    # Reconstruct the line with proper formatting
                    if 'normal' in line_lower:
                        output_line = f"  facet normal {x_rot:.6e} {y_rot:.6e} {z_rot:.6e}\n"
                    else:  # vertex
                        output_line = f"      vertex {x_rot:.6e} {y_rot:.6e} {z_rot:.6e}\n"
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
    
    return True

def process_stl_file(input_path, output_path):
    """Process and rotate an STL file (auto-detect format)"""
    print(f"Processing: {input_path.name}")
    
    try:
        # Check if file is binary or ASCII
        is_binary = is_binary_stl(input_path)
        
        if is_binary:
            print(f"  Format: Binary STL", end="")
            success = process_binary_stl(input_path, output_path)
        else:
            print(f"  Format: ASCII STL", end="")
            success = process_ascii_stl(input_path, output_path)
        
        if success:
            print(f" → ✅ Rotated successfully")
        return success
        
    except Exception as e:
        print(f" → ❌ Error: {str(e)}")
        return False

def get_stl_info(filename):
    """Get basic information about an STL file"""
    try:
        if is_binary_stl(filename):
            with open(filename, 'rb') as f:
                f.seek(80)
                num_triangles = struct.unpack('I', f.read(4))[0]
                return f"Binary STL, {num_triangles} triangles"
        else:
            with open(filename, 'r', encoding='utf-8', errors='ignore') as f:
                content = f.read()
                triangle_count = content.count('endfacet')
                return f"ASCII STL, {triangle_count} triangles"
    except:
        return "Unknown format"

# Main execution
if __name__ == "__main__":
    print("="*60)
    print("Windsor STL Rotation Tool - 90° about X-axis")
    print("Handles both ASCII and Binary STL files")
    print("="*60)
    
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
    
    print(f"\nFound {len(windsor_files)} Windsor STL files")
    print(f"Input directory: {geom_dir}")
    print(f"Output directory: {rotated_dir}\n")
    
    # Show info about first file
    print("Sample file info:")
    first_file = windsor_files[0]
    print(f"  {first_file.name}: {get_stl_info(first_file)}")
    print("-" * 60)
    
    success_count = 0
    failed_files = []
    
    for i, stl_file in enumerate(windsor_files, 1):
        print(f"\n[{i}/{len(windsor_files)}] ", end="")
        output_file = rotated_dir / stl_file.name
        if process_stl_file(stl_file, output_file):
            success_count += 1
        else:
            failed_files.append(stl_file.name)
    
    print(f"\n{'='*60}")
    print(f"✅ Successfully rotated {success_count}/{len(windsor_files)} files")
    
    if failed_files:
        print(f"\n❌ Failed files:")
        for fname in failed_files:
            print(f"  - {fname}")
    
    if success_count > 0:
        print(f"\nRotated files saved in: {rotated_dir}")
        print(f"\nTo use the rotated files:")
        print(f"  1. Backup originals:")
        print(f"     mkdir -p {geom_dir}/original_backup")
        print(f"     cp {geom_dir}/windsor*.stl {geom_dir}/original_backup/")
        print(f"\n  2. Replace with rotated versions:")
        print(f"     cp {rotated_dir}/windsor*.stl {geom_dir}/")
        
        if Path("constant/triSurface").exists():
            print(f"\n  3. Update constant/triSurface:")
            print(f"     cp {rotated_dir}/windsor*.stl constant/triSurface/")
    
    print(f"{'='*60}")
