classdef(Abstract) DMD < handle
    methods(Access = public)
        apply(obj,dataArray)
        applySequence(obj,sequence)
        sizeOfArray = getSizeOfPixelArray(obj)
        dispose(obj)
    end
end