classdef ChannelBERMeter < matlab.System

    properties (Nontunable)
        ModIndex (1,1) double {mustBeMember(ModIndex,[1 2 3])} = 2
        SoftBitOneIsPositive (1,1) logical = true
    end

    properties (Access = private)
        TotalErr
        TotalBits
    end

    methods
        function obj = ChannelBERMeter(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.TotalErr  = 0;
            obj.TotalBits = 0;
        end

        function resetImpl(obj)
            obj.TotalErr  = 0;
            obj.TotalBits = 0;
        end

        function stats = stepImpl(obj, txCw, rxSoft, gIn)
            g = round(double(gIn));
            txBits = double(txCw(1:g)) > 0.5;
            if obj.SoftBitOneIsPositive
                rxBits = double(rxSoft(1:g)) > 0;
            else
                rxBits = double(rxSoft(1:g)) < 0;
            end
            obj.TotalErr  = obj.TotalErr + sum(txBits ~= rxBits);
            obj.TotalBits = obj.TotalBits + g;
            if obj.TotalBits > 0
                ber = obj.TotalErr / obj.TotalBits;
            else
                ber = 0;
            end
            stats = [ber; obj.TotalErr; obj.TotalBits];
        end

        function num = getNumInputsImpl(~)
            num = 3;
        end

        function num = getNumOutputsImpl(~)
            num = 1;
        end

        function s1 = getOutputSizeImpl(~)
            s1 = [3, 1];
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

        function [n1, n2, n3] = getInputNamesImpl(~)
            n1 = 'Tx'; n2 = 'RxSoft'; n3 = 'G';
        end

        function n1 = getOutputNamesImpl(~)
            n1 = 'BER';
        end

        function icon = getIconImpl(~)
            icon = sprintf('Channel\nBER Meter');
        end
    end
end
