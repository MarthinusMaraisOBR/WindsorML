#!/usr/bin/env python3
"""Rotate VTU files by 90 degrees about X-axis - properly handles binary format"""

import os
import sys
import xml.etree.ElementTree as ET
import numpy as np
import base64
import struct
from pathlib import Path

def rotate_x_90(point):
    """Rotate a point by 90 degrees about X-axis"""
    x, y, z = point
    return [x, -z, y]

def decode_binary_base64(data_text, dtype):
    """Decode base64 encoded binary data"""
    # Remove whitespace and decode base64
    clean_data = ''.join(data_text.split())
    binary_data = base64.b64decode(clean_data)
    
    # Determine format string for struct
    if dtype == "Float32":
        fmt = 'f'
        size = 4
    elif dtype == "Float64":
        fmt = 'd'  
        size = 8
    elif dtype == "Int32":
        fmt = 'i'
        size = 4
    else:
        print(f"    Unknown dtype: {dtype}, assuming Float32")
        fmt = 'f'
        size = 4
    
    # Unpack binary data
    num_values = len(binary_data) // size
    values = struct.unpack(f'<{num_values}{fmt}', binary_data[:num_values*size])
    
    return list(values)

def encode_binary_base64(values, dtype):
    """Encode values to base64 binary format"""
    # Determine format string
    if dtype == "Float32":
        fmt = 'f'
    elif dtype == "Float64":
        fmt = 'd'
    elif dtype == "Int32":
        fmt = 'i'
    else:
        fmt = 'f'
    
    # Pack values to binary
    binary_data = struct.pack(f'<{len(values)}{fmt}', *values)
    
    # Encode to base64 and add newlines for readability
    b64_data = base64.b64encode(binary_data).decode('ascii')
    
    # Add newlines every 76 characters (standard base64 line length)
    lines = [b64_data[i:i+76] for i in range(0, len(b64_data), 76)]
    
    return '\n        ' + '\n        '.join(lines) + '\n      '

def rotate_vtu_file(input_path, output_path):
    """Rotate a VTU file by 90 degrees about X-axis"""
    
    try:
        # Read the file content
        with open(input_path, 'r', encoding='utf-8', errors='ignore') as f:
            content = f.read()
        
        # Parse XML
        root = ET.fromstring(content)
        
        points_rotated = 0
        
        # Process all Piece elements
        for piece in root.findall('.//Piece'):
            # Get number of points
            num_points = int(piece.get('NumberOfPoints', '0'))
            
            if num_points == 0:
                continue
                
            # Find Points DataArray
            points_elem = piece.find('Points')
            if points_elem is not None:
                data_array = points_elem.find('DataArray')
                if data_array is not None:
                    dtype = data_array.get('type', 'Float32')
                    format_type = data_array.get('format', 'ascii')
                    
                    if format_type == 'binary' and data_array.text:
                        # Decode binary data
                        try:
                            values = decode_binary_base64(data_array.text, dtype)
                            
                            # Should have 3 * num_points values
                            if len(values) == 3 * num_points:
                                # Reshape and rotate
                                points = np.array(values).reshape(num_points, 3)
                                
                                for i in range(num_points):
                                    points[i] = rotate_x_90(points[i])
                                
                                # Encode back
                                rotated_values = points.flatten().tolist()
                                data_array.text = encode_binary_base64(rotated_values, dtype)
                                
                                points_rotated += num_points
                            else:
                                print(f"    Unexpected number of values: {len(values)} (expected {3*num_points})")
                                
                        except Exception as e:
                            print(f"    Error processing binary points: {e}")
                    
                    elif format_type == 'ascii' and data_array.text:
                        # ASCII format
                        values = list(map(float, data_array.text.split()))
                        
                        if len(values) == 3 * num_points:
                            points = np.array(values).reshape(num_points, 3)
                            
                            for i in range(num_points):
                                points[i] = rotate_x_90(points[i])
                            
                            data_array.text = ' '.join(f'{v:.6e}' for v in points.flatten())
                            points_rotated += num_points
        
        # Also rotate vector data
        for data_array in root.findall('.//PointData/DataArray'):
            name = data_array.get('Name', '')
            components = int(data_array.get('NumberOfComponents', '1'))
            
            if components == 3 and any(kw in name.lower() for kw in ['normal', 'velocity', 'vector']):
                dtype = data_array.get('type', 'Float32')
                format_type = data_array.get('format', 'ascii')
                
                if format_type == 'binary' and data_array.text:
                    try:
                        values = decode_binary_base64(data_array.text, dtype)
                        num_vectors = len(values) // 3
                        vectors = np.array(values).reshape(num_vectors, 3)
                        
                        for i in range(num_vectors):
                            vectors[i] = rotate_x_90(vectors[i])
                        
                        rotated_values = vectors.flatten().tolist()
                        data_array.text = encode_binary_base64(rotated_values, dtype)
                        
                    except Exception as e:
                        print(f"    Could not rotate {name}: {e}")
        
        # Write output
        tree = ET.ElementTree(root)
        tree.write(output_path, encoding='utf-8', xml_declaration=True)
        
        return points_rotated
        
    except Exception as e:
        print(f"  Error: {e}")
        return 0

def main():
    """Main function"""
    print("=" * 60)
    print("VTU Binary File Rotation Tool - 90° about X-axis")
    print("=" * 60)
    
    if len(sys.argv) > 1:
        input_dir = Path(sys.argv[1])
    else:
        input_dir = Path("/mnt/windows/OpenFOAM/surfaces")
    
    if not input_dir.exists():
        print(f"Error: Directory '{input_dir}' does not exist!")
        sys.exit(1)
    
    output_dir = input_dir / "rotated"
    output_dir.mkdir(exist_ok=True)
    
    vtu_files = sorted(input_dir.glob("*.vtu"))
    
    if not vtu_files:
        print(f"No VTU files found in {input_dir}")
        sys.exit(1)
    
    print(f"Found {len(vtu_files)} VTU files")
    print(f"Output directory: {output_dir}")
    print("-" * 60)
    
    total_points = 0
    success_count = 0
    
    for i, vtu_file in enumerate(vtu_files, 1):
        print(f"[{i}/{len(vtu_files)}] {vtu_file.name}: ", end="")
        output_file = output_dir / vtu_file.name
        
        points = rotate_vtu_file(vtu_file, output_file)
        
        if points > 0:
            print(f"✅ {points} points rotated")
            total_points += points
            success_count += 1
        else:
            print(f"⚠️ No points rotated")
    
    print("=" * 60)
    print(f"Processed {success_count}/{len(vtu_files)} files successfully")
    print(f"Total points rotated: {total_points}")
    
    if success_count > 0:
        print(f"\nTo use rotated files:")
        print(f"  cp {output_dir}/*.vtu {input_dir}/")

if __name__ == "__main__":
    main()
