classdef TBChannelDecoder < matlab.System

    properties (Nontunable)
        ModIndex      (1,1) double {mustBeMember(ModIndex,[1 2 3])} = 2
        CodewordIndex (1,1) double {mustBeMember(CodewordIndex,[1 2])} = 1
    end

    properties (Access = private)
        P
        ChsRM
    end

    methods
        function obj = TBChannelDecoder(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.P = mimo_ofdm_params(obj.ModIndex, 1, 12.1, 1);
            obj.ChsRM = struct('Modulation', obj.P.ModName, ...
                               'NLayers',    2, ...
                               'TxScheme',   'SpatialMux', ...
                               'NSoftbits',  0);
        end

        function tbCrcOut = stepImpl(obj, softIn, gIn)
            g = round(double(gIn));
            rec = lteRateRecoverTurbo(double(softIn(1:g)), obj.P.TBS, 0, obj.ChsRM);
            dec = lteTurboDecode(rec, obj.P.TurboIterations);
            blk = lteCodeBlockDesegment(dec, obj.P.TBS + 24);
            tbCrcOut = double(blk(:));
        end

        function num = getNumInputsImpl(~)
            num = 2;
        end

        function num = getNumOutputsImpl(~)
            num = 1;
        end

        function s1 = getOutputSizeImpl(obj)
            p = mimo_ofdm_params(obj.ModIndex, 1, 12.1, 1);
            s1 = [p.TBS + 24, 1];
        end

        function d1 = getOutputDataTypeImpl(~)
            d1 = 'double';
        end

        function c1 = isOutputComplexImpl(~)
            c1 = false;
        end

        function f1 = isOutputFixedSizeImpl(~)
            f1 = true;
        end

        function [n1, n2] = getInputNamesImpl(~)
            n1 = 'in';
            n2 = 'G';
        end

        function n1 = getOutputNamesImpl(~)
            n1 = 'decTbData';
        end

        function icon = getIconImpl(obj)
            icon = sprintf('TB Channel\nDecoding %d', obj.CodewordIndex);
        end
    end
end
