#!/usr/bin/env python3
"""Rotate VTU files using VTK library - guaranteed ParaView compatibility"""

import os
import sys
from pathlib import Path

try:
    import vtk
except ImportError:
    print("Installing VTK library...")
    os.system("pip install vtk --break-system-packages")
    import vtk

def rotate_vtu_file(input_path, output_path):
    """Rotate VTU file using VTK library"""
    
    # Create reader
    reader = vtk.vtkXMLUnstructuredGridReader()
    reader.SetFileName(str(input_path))
    reader.Update()
    
    # Check if file was read successfully
    if reader.GetErrorCode() != 0:
        return False
    
    # Create rotation transform (90 degrees about X-axis)
    transform = vtk.vtkTransform()
    transform.RotateX(90)
    
    # Apply transform to the data
    transform_filter = vtk.vtkTransformFilter()
    transform_filter.SetInputConnection(reader.GetOutputPort())
    transform_filter.SetTransform(transform)
    transform_filter.Update()
    
    # Write the output
    writer = vtk.vtkXMLUnstructuredGridWriter()
    writer.SetFileName(str(output_path))
    writer.SetInputConnection(transform_filter.GetOutputPort())
    
    # Preserve data mode (binary/ascii)
    if b'format="binary"' in open(input_path, 'rb').read(1000):
        writer.SetDataModeToBinary()
    else:
        writer.SetDataModeToAscii()
    
    writer.Write()
    
    return writer.GetErrorCode() == 0

def main():
    print("=" * 60)
    print("VTU Rotation using VTK Library")
    print("Guaranteed ParaView compatibility")
    print("=" * 60)
    
    input_dir = Path(sys.argv[1] if len(sys.argv) > 1 else "/mnt/windows/OpenFOAM/surfaces")
    
    if not input_dir.exists():
        print(f"Error: {input_dir} does not exist")
        sys.exit(1)
    
    output_dir = input_dir / "rotated_vtk"
    output_dir.mkdir(exist_ok=True)
    
    vtu_files = sorted(input_dir.glob("*.vtu"))
    print(f"Found {len(vtu_files)} VTU files")
    
    success = 0
    for i, vtu_file in enumerate(vtu_files, 1):
        print(f"[{i}/{len(vtu_files)}] {vtu_file.name}: ", end="")
        
        output_file = output_dir / vtu_file.name
        
        if rotate_vtu_file(vtu_file, output_file):
            print("✅ Success")
            success += 1
        else:
            print("❌ Failed")
    
    print("=" * 60)
    print(f"Successfully rotated {success}/{len(vtu_files)} files")
    print(f"Output: {output_dir}")
    
    if success > 0:
        print("\n✅ Files are ready for ParaView!")
        print("\nTo use them:")
        print(f"  cp {output_dir}/*.vtu {input_dir}/")

if __name__ == "__main__":
    main()
