#!/bin/bash

echo "========================================================================="
echo "Checking and Fixing Windsor Boundary Conditions"
echo "========================================================================="

# First, let's see what patches the mesh actually has
echo "Step 1: Checking what patches exist in the mesh..."
echo "--------------------------------------------------------"

source /home/g19user/OpenFOAM-v2412/etc/bashrc

if [ -f "constant/polyMesh/boundary" ]; then
    echo "Patches in mesh:"
    grep -E "^\s+[a-zA-Z]" constant/polyMesh/boundary | grep -v "type\|nFaces\|startFace\|{" | sed 's/^[ \t]*/  - /'
else
    echo "No mesh found - need to check after meshing"
fi

echo ""
echo "Step 2: Checking current boundary conditions in 0/ files..."
echo "--------------------------------------------------------"

for file in 0/U 0/p 0/k 0/omega 0/nut; do
    if [ -f "$file" ]; then
        echo "$file has these patches:"
        grep "^[ \t]*[a-zA-Z]" "$file" | grep -B1 "{" | grep -v "{" | grep -v "^--$" | sed 's/^[ \t]*/  - /'
        
        if grep -q "windsor" "$file"; then
            echo "  ✅ windsor found"
        else
            echo "  ❌ windsor NOT found"
        fi
        echo ""
    fi
done

echo "Step 3: The problem appears to be duplicate entries or formatting"
echo "--------------------------------------------------------"
echo "Let me check the actual structure of 0/U..."
echo ""

if [ -f "0/U" ]; then
    echo "Boundary field section of 0/U:"
    sed -n '/boundaryField/,/^}/p' 0/U | head -30
fi

echo ""
echo "========================================================================="
echo "DIAGNOSIS: The files likely have formatting issues"
echo "========================================================================="
echo "Creating properly formatted boundary condition files..."

# Create fresh, properly formatted BC files
cat > 0/U.fixed << 'EOF'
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
    class       volVectorField;
    location    "0";
    object      U;
}
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

dimensions      [0 1 -1 0 0 0 0];

internalField   uniform (1 0 0);

boundaryField
{
    inlet
    {
        type            fixedValue;
        value           uniform (1 0 0);
    }
    
    outlet
    {
        type            inletOutlet;
        inletValue      uniform (0 0 0);
        value           uniform (1 0 0);
    }
    
    lowerWall
    {
        type            fixedValue;
        value           uniform (0 0 0);
    }
    
    upperWall
    {
        type            slip;
    }
    
    frontAndBack
    {
        type            slip;
    }
    
    windsor
    {
        type            fixedValue;
        value           uniform (0 0 0);
    }
}

// ************************************************************************* //
EOF

cat > 0/p.fixed << 'EOF'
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
    class       volScalarField;
    object      p;
}
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

dimensions      [0 2 -2 0 0 0 0];

internalField   uniform 0;

boundaryField
{
    inlet
    {
        type            zeroGradient;
    }
    
    outlet
    {
        type            fixedValue;
        value           uniform 0;
    }
    
    lowerWall
    {
        type            zeroGradient;
    }
    
    upperWall
    {
        type            zeroGradient;
    }
    
    frontAndBack
    {
        type            zeroGradient;
    }
    
    windsor
    {
        type            zeroGradient;
    }
}

// ************************************************************************* //
EOF

cat > 0/k.fixed << 'EOF'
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
    class       volScalarField;
    object      k;
}
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

dimensions      [0 2 -2 0 0 0 0];

internalField   uniform 0.375;

boundaryField
{
    inlet
    {
        type            fixedValue;
        value           uniform 0.375;
    }
    
    outlet
    {
        type            zeroGradient;
    }
    
    lowerWall
    {
        type            kqRWallFunction;
        value           uniform 0.375;
    }
    
    upperWall
    {
        type            slip;
    }
    
    frontAndBack
    {
        type            slip;
    }
    
    windsor
    {
        type            kqRWallFunction;
        value           uniform 0.375;
    }
}

// ************************************************************************* //
EOF

cat > 0/omega.fixed << 'EOF'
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
    class       volScalarField;
    object      omega;
}
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

dimensions      [0 0 -1 0 0 0 0];

internalField   uniform 3.75;

boundaryField
{
    inlet
    {
        type            fixedValue;
        value           uniform 3.75;
    }
    
    outlet
    {
        type            zeroGradient;
    }
    
    lowerWall
    {
        type            omegaWallFunction;
        value           uniform 3.75;
    }
    
    upperWall
    {
        type            slip;
    }
    
    frontAndBack
    {
        type            slip;
    }
    
    windsor
    {
        type            omegaWallFunction;
        value           uniform 3.75;
    }
}

// ************************************************************************* //
EOF

cat > 0/nut.fixed << 'EOF'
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
    class       volScalarField;
    object      nut;
}
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

dimensions      [0 2 -1 0 0 0 0];

internalField   uniform 0;

boundaryField
{
    inlet
    {
        type            calculated;
        value           uniform 0;
    }
    
    outlet
    {
        type            calculated;
        value           uniform 0;
    }
    
    lowerWall
    {
        type            nutkWallFunction;
        value           uniform 0;
    }
    
    upperWall
    {
        type            calculated;
        value           uniform 0;
    }
    
    frontAndBack
    {
        type            calculated;
        value           uniform 0;
    }
    
    windsor
    {
        type            nutkWallFunction;
        value           uniform 0;
    }
}

// ************************************************************************* //
EOF

echo ""
echo "Step 4: Replacing old BC files with fixed ones..."
echo "--------------------------------------------------------"

# Backup originals and replace
for file in U p k omega nut; do
    if [ -f "0/$file.fixed" ]; then
        cp "0/$file" "0/$file.backup_old" 2>/dev/null
        mv "0/$file.fixed" "0/$file"
        echo "  ✅ Replaced 0/$file with properly formatted version"
    fi
done

echo ""
echo "Step 5: Final verification..."
echo "--------------------------------------------------------"

for file in 0/U 0/p 0/k 0/omega 0/nut; do
    if [ -f "$file" ]; then
        echo -n "$file: "
        if grep -q "windsor" "$file"; then
            echo "✅ windsor patch present"
        else
            echo "❌ windsor patch missing"
        fi
    fi
done

echo ""
echo "========================================================================="
echo "Fix Complete!"
echo "========================================================================="
echo ""
echo "The boundary condition files have been recreated with proper formatting."
echo "All files now include the windsor patch."
echo ""
echo "Next steps:"
echo "1. Test with a single geometry:"
echo "   ./runSingleGeometry 45"
echo ""
echo "2. If successful, continue with remaining:"
echo "   for i in {46..50}; do ./runSingleGeometry \$i; done"
echo ""
echo "========================================================================="
