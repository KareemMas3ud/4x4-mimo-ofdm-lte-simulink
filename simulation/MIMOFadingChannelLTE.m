classdef MIMOFadingChannelLTE < matlab.System

    properties (Nontunable)
        ChanIndex (1,1) double {mustBeMember(ChanIndex,[1 2 3 4 5 6])} = 4
    end

    properties (Access = private)
        P
        StepCount
    end

    methods
        function obj = MIMOFadingChannelLTE(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.P = mimo_ofdm_params(2, obj.ChanIndex, 12.1, 1);
            obj.StepCount = 0;
        end

        function resetImpl(obj)
            obj.StepCount = 0;
        end

        function rxWave = stepImpl(obj, txWave, nS)
            if obj.ChanIndex == 1
                rxWave = complex(txWave);
                return;
            end
            nsVal = mod(round(double(nS)), 10);
            frameIdx = floor(obj.StepCount / 10);
            obj.StepCount = obj.StepCount + 1;

            cfg = obj.P.chcfg;
            cfg.Seed     = obj.P.FadingBaseSeed + frameIdx;
            cfg.InitTime = nsVal * 1e-3;

            txPad = [txWave; complex(zeros(25, 4))];
            [y, chInfo] = lteFadingChannel(cfg, txPad);
            d = double(chInfo.ChannelFilterDelay);
            rxWave = complex(y(d + 1 : d + obj.P.NSampSf, :));
        end

        function num = getNumInputsImpl(~)
            num = 2;
        end

        function num = getNumOutputsImpl(~)
            num = 1;
        end

        function s1 = getOutputSizeImpl(~)
            s1 = [7680, 4];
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

        function [n1, n2] = getInputNamesImpl(~)
            n1 = 'in'; n2 = 'nS';
        end

        function n1 = getOutputNamesImpl(~)
            n1 = 'y';
        end

        function icon = getIconImpl(obj)
            names = {'AWGN Identity','Flat Static','EPA 0Hz','EPA 5Hz','EVA 5Hz','EVA 70Hz'};
            icon = sprintf('MIMOFadingChan\n(%s)', names{obj.ChanIndex});
        end
    end
end
