classdef TBChannelCoder < matlab.System

    properties (Nontunable)
        ModIndex      (1,1) double {mustBeMember(ModIndex,[1 2 3])} = 2
        CodewordIndex (1,1) double {mustBeMember(CodewordIndex,[1 2])} = 1
    end

    properties (Access = private)
        P
        ChsRM
    end

    methods
        function obj = TBChannelCoder(varargin)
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

        function [cwOut, gOut] = stepImpl(obj, tbCrcIn, nS)
            sf = mod(round(double(nS)), 10);
            gOut = obj.P.Gsf(sf + 1, obj.CodewordIndex);
            cbs = lteCodeBlockSegment(double(tbCrcIn(:)));
            turbo = lteTurboEncode(cbs);
            rm = lteRateMatchTurbo(turbo, gOut, 0, obj.ChsRM);
            cwOut = zeros(obj.P.Gmax, 1);
            cwOut(1:gOut) = double(rm);
        end

        function num = getNumInputsImpl(~)
            num = 2;
        end

        function num = getNumOutputsImpl(~)
            num = 2;
        end

        function [s1, s2] = getOutputSizeImpl(obj)
            p = mimo_ofdm_params(obj.ModIndex, 1, 12.1, 1);
            s1 = [p.Gmax, 1];
            s2 = [1, 1];
        end

        function [d1, d2] = getOutputDataTypeImpl(~)
            d1 = 'double';
            d2 = 'double';
        end

        function [c1, c2] = isOutputComplexImpl(~)
            c1 = false;
            c2 = false;
        end

        function [f1, f2] = isOutputFixedSizeImpl(~)
            f1 = true;
            f2 = true;
        end

        function [n1, n2] = getInputNamesImpl(~)
            n1 = 'in';
            n2 = 'nS';
        end

        function [n1, n2] = getOutputNamesImpl(~)
            n1 = 'out';
            n2 = 'G';
        end

        function icon = getIconImpl(obj)
            icon = sprintf('TB Channel\nCoding %d', obj.CodewordIndex);
        end
    end
end
