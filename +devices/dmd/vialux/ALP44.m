classdef ALP44 < DMD
    % Dependency
    % - Path to https://github.com/yuki-asagoe/ALPTool
    
    properties(Access = private)
        API
        Device alpdevice
        DeviceID
        WorkingSequence alpsequence
    end

    methods
        function obj = ALP44(deviceNumber)
            arguments(Input)
                deviceNumber int32 = 0;
            end
            api = alpV44x64('alpV44x64',false);
            device = alpdevice();  
            [ result, deviceid ] = device.alloc(deviceNumber);
            if result ~= device.OK
                error("Failed to allocate ALP Device");
            end
            obj.API = api;
            obj.Device = device;
            obj.DeviceID = deviceid;
        end

        function apply(obj,dataArray)
            if ~all(size(dataArray) == obj.getSizeOfPixelArray())
                error("Incorrect size["+size(dataArray)+"] / needed ["+obj.getSizeOfPixelArray()+"]");
            end
            obj.Device.put(uint8(clip(round(255 * dataArray),255,0)));
        end

        function applySequence(obj,sequenceData,options)
            arguments(Input)
                obj device.dmd.ALP44
                sequenceData (:,:,:) double % (width,height,imageNumber)

                options.bitdepth = 1;
                options.illuminateTime_us = 1eu6;
                options.pictureTime_us = 1eu6;
                options.triggerDelay = 0;
                options.vdDelay = 0;
                options.loop logical = false;
                options.waitIfNotLoop logical = false;
                options.onlyUpload logical = false;
            end
            if ~isempty(obj.WorkingSequence)
                obj.Device.stop(obj.WorkingSequence);
                obj.WorkingSequence.free();
            end
            seqObj = alpsequence(obj.Device);

            [returnValue, sequenceid] = seqObj.alloc(options.bitdepth, size(sequenceData,3));
            if returnValue == obj.Device.api.MEMORY_FULL
                delete(seqObj);
                error("Not enough memory");
            elseif returnValue ~= obj.Device.api.OK
                delete(seqObj);
                error('Can not allocate memory for sequence on device id %i, return value was %i', deviceObj.deviceid, returnValue);
            end

            seqObj.timing( ...
                options.illuminateTime, ...
                options.pictureTime, ...
                options.triggerDelay, ...
                options.triggerDelay + options.illuminateTime, ... % pulse width of trigger signal
                options.vdDelay ...
            );

            returnValue = seqObj.put(deviceObj.api.DEFAULT, size(sequenceData,3), sequenceData);
            if returnValue ~= obj.Device.api.OK
                delete(seqObj);
                error("Failed to upload sequence");
            end

            if ~options.onlyUpload
                if options.loop
                    obj.Device.startcont(seqObj);
                else
                    obj.Device.start(seqObj);
                    if waitIfNotLoop
                        obj.Device.wait();
                    end
                end
            end
            obj.WorkingSequence = seqObj;
        end

        function restartSequence(obj)
            seq = obj.WorkingSequence;
            if isempty(seq)
                return;
            end
            obj.Device.start(seq);
        end

        function stopSequence(obj)
            seq = obj.WorkingSequence;
            if isempty(seq)
                return;
            end
            obj.Device.stop(seq);
        end

        function sizeOfArray = getSizeOfPixelArray(obj)
            sizeOfArray = [obj.Device.height,obj.Device.width];
        end

        function dispose(obj)
        end

        function delete(obj)
            obj.Device.halt();
            obj.Device.free();
            delete(obj.API);
        end
    end
end