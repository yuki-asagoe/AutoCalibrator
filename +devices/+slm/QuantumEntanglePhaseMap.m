classdef QuantumEntanglePhaseMap < handle
    properties (Access = private)
        % Center of modulation array should be on optical axis of incident ray
        XSize double
        YSize double
        XPixelPitch_um double
        YPixelPitch_um double
        FocalLength_um double
        WaveLength_nm double
        Positions_um (:,4) double = []
    end

    methods (Access = public)
        % pixel size of phase map in real optical system
        % xpixelpitch : Unit [μm]
        % ypixelpitch : Unit [μm]
        % --
        % focal length of objective lens that concentrate modulated light
        % focallength : Unit [μm]
        % --
        % wave length of modulated light ray
        % wavelength : Unit [nm]
        function obj = QuantumEntanglePhaseMap(xsize,ysize, xpixelpitch_um, ypixelpitch_um, focallength_um, wavelength_nm)
            obj.XSize = xsize;
            obj.YSize = ysize;
            obj.XPixelPitch_um=xpixelpitch_um;
            obj.YPixelPitch_um=ypixelpitch_um;
            obj.FocalLength_um=focallength_um;
            obj.WaveLength_nm=wavelength_nm;
        end
        % x,y,z : Unit [μm]
        % (x,y,z) = (0,0,0) is at center of optical system on focal plane
        function addSpot(obj,x_um,y_um,z_um,power)
            arguments(Input)
                obj
                x_um {mustBeNumeric}
                y_um {mustBeNumeric}
                z_um {mustBeNumeric}
                power = 1
            end
            obj.Positions_um = [obj.Positions_um;[x_um,y_um,z_um,power]];

            wavelength_um = obj.WaveLength_nm * 10^(-3);
            if abs(x_um * obj.XPixelPitch_um / (wavelength_um*obj.FocalLength_um)) > 0.5 ...
                    || abs(y_um * obj.YPixelPitch_um / (wavelength_um*obj.FocalLength_um)) > 0.5
                warning("This spot might exceed maximum frequency limit of SLM, so this spot might not be concentrated well in focal plane")
            end
        end
        function phasearray = getPhaseArray(obj)
            modulationArray = zeros(obj.YSize,obj.XSize);
            [coordinatesMeshX,coordinatesMeshY] = meshgrid( ...
                (-obj.XSize/2):1:((obj.XSize-1)-obj.XSize/2), ...
                (-obj.YSize/2):1:((obj.YSize-1)-obj.YSize/2) ...
            );
            coordinatesMeshX_um = obj.XPixelPitch_um * coordinatesMeshX;
            coordinatesMeshY_um = obj.YPixelPitch_um * coordinatesMeshY;
            wavelength_um = obj.WaveLength_nm * 10^(-3);

            angleArray = angle(coordinatesMeshX + coordinatesMeshY * 1i);
            spotCount = size(obj.Positions_um,1);
            for i = 1:spotCount
                indices = or(...
                    isbetween(angleArray,pi * ((i-1)/spotCount),pi * (i/spotCount)), ...
                    isbetween(angleArray,pi * (-1+(i-1)/spotCount),pi * (-1+i/spotCount)) ...
                );
                xMesh = coordinatesMeshX_um(indices);
                yMesh = coordinatesMeshY_um(indices);
                x_um = obj.Positions_um(i,1);
                y_um = obj.Positions_um(i,2);
                z_um = obj.Positions_um(i,3);
                modulationArray(indices) = ...
                    ... % X Y shift
                    -2*pi * (x_um*xMesh+y_um*yMesh)/(wavelength_um*obj.FocalLength_um) + ...
                    ... % Z shift
                    pi * z_um * (xMesh.^2 + yMesh.^2) / (wavelength_um*obj.FocalLength_um^2 ...
                );
            end
            phasearray = wrapToPi(modulationArray);
        end
    end
end