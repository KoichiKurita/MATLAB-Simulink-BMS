classdef AesCmacTest < matlab.unittest.TestCase
    %AESCMACTEST 暗号処理を、規格に載っている計算例と照合する

    properties (TestParameter)
        % RFC 4493 の計算例（メッセージの長さ [バイト] と、期待するMAC）
        Vector = struct( ...
            "empty",         struct("Length",  0, "Mac", "bb1d6929e95937287fa37d129b756746"), ...
            "oneBlock",      struct("Length", 16, "Mac", "070a16b46b4d4144f79bdd9dd04a287c"), ...
            "partialBlock",  struct("Length", 40, "Mac", "dfa66747de9ae63030ca32611497c827"), ...
            "fourBlocks",    struct("Length", 64, "Mac", "51f0bebf7e3b9d92fc49741779363cfe"));
    end

    methods (Test)
        function aesMatchesFips197(tc)
            % REQ-SEC-002: FIPS 197 付録Cの計算例
            block = hexToBytes("00112233445566778899aabbccddeeff");
            key   = hexToBytes("000102030405060708090a0b0c0d0e0f");
            tc.verifyEqual(bms.aes128Encrypt(block, key), ...
                hexToBytes("69c4e0d86a7b0430d8cdb78070b4c55a"));
        end

        function cmacMatchesRfc4493(tc, Vector)
            % REQ-SEC-002: RFC 4493 の計算例
            key = hexToBytes("2b7e151628aed2a6abf7158809cf4f3c");
            message = hexToBytes("6bc1bee22e409f96e93d7e117393172a" ...
                + "ae2d8a571e03ac9c9eb76fac45af8e51" ...
                + "30c81c46a35ce411e5fbc1191a0a52ef" ...
                + "f69f2445df4f9b17ad2b417be66c3710");
            tc.verifyEqual(bms.aesCmac(message(1:Vector.Length), key), hexToBytes(Vector.Mac));
        end
    end
end

function bytes = hexToBytes(hex)
    bytes = uint8(sscanf(hex, "%2x").');
end
