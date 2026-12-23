classdef PDSCHSymbolGenerator < matlab.System

    properties (Nontunable)
        ModIndex (1,1) double {mustBeMember(ModIndex,[1 2 3])} = 2
    end

    properties (Access = private)
        P
    end

    methods
        function obj = PDSCHSymbolGenerator(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.P = mimo_ofdm_params(obj.ModIndex, 1, 12.1, 1);
        end

        function [symOut, gdOut, txSym] = stepImpl(obj, cw1, g1In, cw2, g2In, nS)
            sf = mod(round(double(nS)), 10);
            enb = obj.P.enb;
            enb.NSubframe = sf;

            g1 = round(double(g1In));
            g2 = round(double(g2In));
            c1 = double(cw1(1:g1));
            c2 = double(cw2(1:g2));

            precoded = ltePDSCH(enb, obj.P.pdsch, {c1, c2});
            gdOut = size(precoded, 1);

            symOut = complex(zeros(obj.P.GdMax, 4));
            symOut(1:gdOut, :) = precoded;

            prbs = ltePDSCHPRBS(enb, obj.P.pdsch.RNTI, 0, g1);
            scr  = xor(c1 > 0.5, prbs);
            mod1 = lteSymbolModulate(scr, obj.P.ModName);
            txSym = complex(mod1(1:obj.P.NScat));
        end

        function num = getNumInputsImpl(~)
            num = 5;
        end

        function num = getNumOutputsImpl(~)
            num = 3;
        end

        function [s1, s2, s3] = getOutputSizeImpl(obj)
            p = mimo_ofdm_params(obj.ModIndex, 1, 12.1, 1);
            s1 = [p.GdMax, 4];
            s2 = [1, 1];
            s3 = [p.NScat, 1];
        end

        function [d1, d2, d3] = getOutputDataTypeImpl(~)
            d1 = 'double'; d2 = 'double'; d3 = 'double';
        end

        function [c1, c2, c3] = isOutputComplexImpl(~)
            c1 = true; c2 = false; c3 = true;
        end

        function [f1, f2, f3] = isOutputFixedSizeImpl(~)
            f1 = true; f2 = true; f3 = true;
        end

        function [n1, n2, n3, n4, n5] = getInputNamesImpl(~)
            n1 = 'CW1'; n2 = 'G1'; n3 = 'CW2'; n4 = 'G2'; n5 = 'nS';
        end

        function [n1, n2, n3] = getOutputNamesImpl(~)
            n1 = 'sym'; n2 = 'Gd'; n3 = 'txSym';
        end

        function icon = getIconImpl(~)
            icon = sprintf('PDSCH Symbol\nGenerator');
        end
    end
end
