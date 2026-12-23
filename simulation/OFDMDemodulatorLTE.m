classdef OFDMDemodulatorLTE < matlab.System

    properties (Access = private)
        P
    end

    methods
        function obj = OFDMDemodulatorLTE(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.P = mimo_ofdm_params(2, 1, 12.1, 1);
        end

        function rxGrid = stepImpl(obj, rxWave)
            rxGrid = complex(lteOFDMDemodulate(obj.P.enb, rxWave));
        end

        function num = getNumInputsImpl(~)
            num = 1;
        end

        function num = getNumOutputsImpl(~)
            num = 1;
        end

        function s1 = getOutputSizeImpl(~)
            s1 = [300, 14, 4];
        end

        function d1 = getOutputDataTypeImpl(~)
            d1 = 'double';
        end

        function c1 = isOutputComplexImpl(~)
            c1 = true;
        end

        function f1 = isOutputFixedSizeImpl(~)
            f1 = true;
        end

        function n1 = getInputNamesImpl(~)
            n1 = 'Rx';
        end

        function n1 = getOutputNamesImpl(~)
            n1 = 'grid';
        end

        function icon = getIconImpl(~)
            icon = sprintf('OFDM\nDemodulator');
        end
    end
end
