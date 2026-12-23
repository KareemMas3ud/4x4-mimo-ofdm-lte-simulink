classdef ChannelEstimatorCRS < matlab.System

    properties (Access = private)
        P
    end

    methods
        function obj = ChannelEstimatorCRS(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.P = mimo_ofdm_params(2, 1, 12.1, 1);
        end

        function [hest, noiseEst] = stepImpl(obj, rxGrid, nS)
            sf = mod(round(double(nS)), 10);
            enb = obj.P.enb;
            enb.NSubframe = sf;
            [hest, noiseEst] = lteDLChannelEstimate(enb, obj.P.cec, rxGrid);
            hest = complex(double(hest));
            noiseEst = max(real(double(noiseEst)), 1e-12);
        end

        function num = getNumInputsImpl(~)
            num = 2;
        end

        function num = getNumOutputsImpl(~)
            num = 2;
        end

        function [s1, s2] = getOutputSizeImpl(~)
            s1 = [300, 14, 4, 4];
            s2 = [1, 1];
        end

        function [d1, d2] = getOutputDataTypeImpl(~)
            d1 = 'double'; d2 = 'double';
        end

        function [c1, c2] = isOutputComplexImpl(~)
            c1 = true; c2 = false;
        end

        function [f1, f2] = isOutputFixedSizeImpl(~)
            f1 = true; f2 = true;
        end

        function [n1, n2] = getInputNamesImpl(~)
            n1 = 'grid'; n2 = 'nS';
        end

        function [n1, n2] = getOutputNamesImpl(~)
            n1 = 'hest'; n2 = 'noiseEst';
        end

        function icon = getIconImpl(~)
            icon = sprintf('CRS Channel\nEstimator');
        end
    end
end
