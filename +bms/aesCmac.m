function mac = aesCmac(message, key)
%AESCMAC AES-CMACでメッセージ認証コード（16バイト）を計算する（RFC 4493）
%   mac = bms.aesCmac(message, key)
%
%   入力:
%     message  任意の長さのバイト列 [uint8]（空でもよい）
%     key      鍵（16バイト）[uint8]

    arguments
        message (1,:) uint8
        key     (1,16) uint8
    end

    k1 = doubleBlock(bms.aes128Encrypt(zeros(1, 16, "uint8"), key));
    n = numel(message);
    numBlocks = max(1, ceil(n / 16));

    if n == 16 * numBlocks
        padded = message;
        subkey = k1;
    else
        % 端数があるときは 1000... のビット列で埋め、別の副鍵を使う
        padded = zeros(1, 16 * numBlocks, "uint8");
        padded(1:n) = message;
        padded(n + 1) = 128;
        subkey = doubleBlock(k1);
    end

    blocks = reshape(padded, 16, numBlocks).';
    blocks(end, :) = bitxor(blocks(end, :), subkey);

    mac = zeros(1, 16, "uint8");
    for k = 1:numBlocks
        mac = bms.aes128Encrypt(bitxor(mac, blocks(k, :)), key);
    end
end

function y = doubleBlock(x)
    % 128ビットの値として1ビット左にずらし、あふれたら定数 0x87 を足し込む
    carry = uint8(x >= 128);
    y = bitor(bitshift(x, 1), [carry(2:16), uint8(0)]);
    y(16) = bitxor(y(16), uint8(135) * carry(1));
end
