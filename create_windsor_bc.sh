#!/bin/bash

echo "========================================================================="
echo "Creating Proper Windsor Boundary Condition Files"
echo "========================================================================="

# Create backup directory
mkdir -p 0_backup
cp 0/* 0_backup/ 2>/dev/null

echo "Creating fresh boundary condition files with windsor patch..."

# Create U file
cat > 0/U << 'EOF'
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

# Create p file
cat > 0/p << 'EOF'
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

# Create k file
cat > 0/k << 'EOF'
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

# Create omega file
cat > 0/omega << 'EOF'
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

# Create nut file
cat > 0/nut << 'EOF'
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
// * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * //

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

echo "✅ Created all boundary condition files with windsor patch"

echo ""
echo "Verification:"
for file in U p k omega nut; do
    if grep -q "windsor" 0/$file; then
        echo "  ✅ 0/$file has windsor patch"
    else
        echo "  ❌ 0/$file missing windsor patch"
    fi
done

echo ""
echo "========================================================================="
echo "Ready to run simulations!"
echo "========================================================================="
echo "Test with: ./runSingleGeometry 45"
