classdef GS_PhaseMap < handle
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

    methods
        function obj = GS_PhaseMap(xsize,ysize, xpixelpitch_um, ypixelpitch_um, focallength_um, wavelength_nm)
            obj.XSize = xsize;
            obj.YSize = ysize;
            obj.XPixelPitch_um=xpixelpitch_um;
            obj.YPixelPitch_um=ypixelpitch_um;
            obj.FocalLength_um=focallength_um;
            obj.WaveLength_nm=wavelength_nm;
        end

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
        function phasearray = getPhaseArray(obj,iteration)
            arguments
                obj devices.slm.GS_PhaseMap
                iteration {mustBePositive} = 20
            end
            xsize = obj.XSize;
            ysize = obj.YSize;
            idealTargetObj = zeros(obj.YSize,obj.XSize);

            wavelength_um = obj.WaveLength_nm * 10^(-3);
            for i = 1:size(obj.Positions_um,1)
                x_um = obj.Positions_um(i,1);
                y_um = obj.Positions_um(i,2);
                power = obj.Positions_um(i,4);

                idealTargetObj( ...
                    round(ysize * (0.5 - y_um * obj.YPixelPitch_um / (wavelength_um*obj.FocalLength_um))), ...
                    round(xsize * (0.5 - x_um * obj.XPixelPitch_um / (wavelength_um*obj.FocalLength_um))) ...
                ) = power;
            end
            idealTargetObj = ifftshift(idealTargetObj);

            modulationArray = ifft2(idealTargetObj);
            modulationArray = modulationArray ./ abs(modulationArray);

            for i = 1:iteration
                targetObj = fft2(modulationArray); % フーリエ射影
                targetObj = idealTargetObj .* targetObj ./ abs(targetObj); % 物体面振幅制約 
                modulationArray = ifft2(targetObj); % 逆フーリエ射影
                modulationArray = modulationArray ./ abs(modulationArray); % ホログラム面振幅制約
            end

            phasearray =angle(modulationArray);
        end
    end
end