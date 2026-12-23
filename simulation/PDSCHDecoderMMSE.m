classdef PDSCHDecoderMMSE < matlab.System

    properties (Nontunable)
        ModIndex (1,1) double {mustBeMember(ModIndex,[1 2 3])} = 2
    end

    properties (Access = private)
        P
    end

    methods
        function obj = PDSCHDecoderMMSE(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.P = mimo_ofdm_params(obj.ModIndex, 1, 12.1, 1);
        end

        function [soft1, g1, soft2, g2, rxPreEq, eqSym] = stepImpl(obj, rxGrid, hest, noiseEst, nS)
            sf = mod(round(double(nS)), 10);
            enb = obj.P.enb;
            enb.NSubframe = sf;

            [ind, info] = ltePDSCHIndices(enb, obj.P.pdsch, obj.P.pdsch.PRBSet);
            g1 = double(info.G(1));
            g2 = double(info.G(2));

            rxRE   = lteExtractResources(ind, rxGrid);
            hestRE = lteExtractResources(ind, hest);
            [cws, symbols] = ltePDSCHDecode(enb, obj.P.pdsch, rxRE, hestRE, double(noiseEst));

            soft1 = zeros(obj.P.Gmax, 1);
            soft2 = zeros(obj.P.Gmax, 1);
            soft1(1:g1) = double(cws{1}(:));
            soft2(1:g2) = double(cws{2}(:));

            rxPreEq = complex(double(rxRE(1:obj.P.NScat, 1)));
            eqSym   = complex(double(symbols{1}(1:obj.P.NScat)));
        end

        function num = getNumInputsImpl(~)
            num = 4;
        end

        function num = getNumOutputsImpl(~)
            num = 6;
        end

        function [s1, s2, s3, s4, s5, s6] = getOutputSizeImpl(obj)
            p = mimo_ofdm_params(obj.ModIndex, 1, 12.1, 1);
            s1 = [p.Gmax, 1]; s2 = [1, 1];
            s3 = [p.Gmax, 1]; s4 = [1, 1];
            s5 = [p.NScat, 1]; s6 = [p.NScat, 1];
        end

        function [d1, d2, d3, d4, d5, d6] = getOutputDataTypeImpl(~)
            d1 = 'double'; d2 = 'double'; d3 = 'double';
            d4 = 'double'; d5 = 'double'; d6 = 'double';
        end

        function [c1, c2, c3, c4, c5, c6] = isOutputComplexImpl(~)
            c1 = false; c2 = false; c3 = false;
            c4 = false; c5 = true;  c6 = true;
        end

        function [f1, f2, f3, f4, f5, f6] = isOutputFixedSizeImpl(~)
            f1 = true; f2 = true; f3 = true;
            f4 = true; f5 = true; f6 = true;
        end

        function [n1, n2, n3, n4] = getInputNamesImpl(~)
            n1 = 'grid'; n2 = 'hest'; n3 = 'noiseEst'; n4 = 'nS';
        end

        function [n1, n2, n3, n4, n5, n6] = getOutputNamesImpl(~)
            n1 = 'CW1'; n2 = 'G1'; n3 = 'CW2'; n4 = 'G2';
            n5 = 'rxPreEq'; n6 = 'eqSym';
        end

        function icon = getIconImpl(~)
            icon = sprintf('PDSCH MMSE\nDecoder');
        end
    end
end
