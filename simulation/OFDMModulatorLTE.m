classdef OFDMModulatorLTE < matlab.System

    properties (Access = private)
        P
    end

    methods
        function obj = OFDMModulatorLTE(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.P = mimo_ofdm_params(2, 1, 12.1, 1);
        end

        function txWave = stepImpl(obj, gridIn)
            txWave = complex(lteOFDMModulate(obj.P.enb, gridIn));
        end

        function num = getNumInputsImpl(~)
            num = 1;
        end

        function num = getNumOutputsImpl(~)
            num = 1;
        end

        function s1 = getOutputSizeImpl(obj)
            if isempty(obj.P)
                s1 = [7680, 4];
            else
                s1 = [obj.P.NSampSf, 4];
            end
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
            n1 = 'grid';
        end

        function n1 = getOutputNamesImpl(~)
            n1 = 'Tx';
        end

        function icon = getIconImpl(~)
            icon = sprintf('OFDM\nModulator');
        end
    end
end
