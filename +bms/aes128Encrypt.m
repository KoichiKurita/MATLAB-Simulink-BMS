function out = aes128Encrypt(block, key)
%AES128ENCRYPT AES-128で16バイトのブロックを1つ暗号化する（FIPS 197）
%   out = bms.aes128Encrypt(block, key) の入出力は、いずれも 1x16 の uint8。
%
%   学習・検証用の実装で、処理時間や消費電力から鍵を推測する攻撃への対策はない。
%   実製品では、HSMや検証済みの暗号ライブラリを使用する。

    arguments
        block (1,16) uint8
        key   (1,16) uint8
    end

    sbox = substitutionTable();
    roundKeys = expandKey(key, sbox);

    % 状態は4x4の行列で、列方向にバイトを並べる
    state = bitxor(reshape(block, 4, 4), roundKeys(:, :, 1));
    for r = 1:9
        state = mixColumns(shiftRows(sbox(double(state) + 1)));
        state = bitxor(state, roundKeys(:, :, r + 1));
    end
    state = bitxor(shiftRows(sbox(double(state) + 1)), roundKeys(:, :, 11));
    out = reshape(state, 1, 16);
end

function roundKeys = expandKey(key, sbox)
    % 鍵から、11回分のラウンド鍵を作る
    rcon = uint8([1 2 4 8 16 32 64 128 27 54]);
    roundKeys = zeros(4, 4, 11, "uint8");
    roundKeys(:, :, 1) = reshape(key, 4, 4);
    for r = 1:10
        prev = roundKeys(:, :, r);
        t = sbox(double(prev([2 3 4 1], 4)) + 1);
        word = reshape(t, 4, 1);
        word(1) = bitxor(word(1), rcon(r));
        for c = 1:4
            word = bitxor(word, prev(:, c));
            roundKeys(:, c, r + 1) = word;
        end
    end
end

function s = shiftRows(s)
    % 行ごとに 0〜3 バイトずつ左に回転する
    s = reshape(s([1 6 11 16 5 10 15 4 9 14 3 8 13 2 7 12]), 4, 4);
end

function m = mixColumns(s)
    % 列ごとに混ぜ合わせる（GF(2^8) 上の行列積）
    next = s([2 3 4 1], :);
    total = bitxor(bitxor(s(1, :), s(2, :)), bitxor(s(3, :), s(4, :)));
    m = bitxor(bitxor(s, repmat(total, 4, 1)), timesTwo(bitxor(s, next)));
end

function y = timesTwo(x)
    % GF(2^8) 上で2倍する
    y = bitxor(bitshift(x, 1), uint8(27) * uint8(x >= 128));
end

function sbox = substitutionTable()
    % FIPS 197 の換字表（S-box）
    sbox = uint8([ ...
         99 124 119 123 242 107 111 197  48   1 103  43 254 215 171 118 ...
        202 130 201 125 250  89  71 240 173 212 162 175 156 164 114 192 ...
        183 253 147  38  54  63 247 204  52 165 229 241 113 216  49  21 ...
          4 199  35 195  24 150   5 154   7  18 128 226 235  39 178 117 ...
          9 131  44  26  27 110  90 160  82  59 214 179  41 227  47 132 ...
         83 209   0 237  32 252 177  91 106 203 190  57  74  76  88 207 ...
        208 239 170 251  67  77  51 133  69 249   2 127  80  60 159 168 ...
         81 163  64 143 146 157  56 245 188 182 218  33  16 255 243 210 ...
        205  12  19 236  95 151  68  23 196 167 126  61 100  93  25 115 ...
         96 129  79 220  34  42 144 136  70 238 184  20 222  94  11 219 ...
        224  50  58  10  73   6  36  92 194 211 172  98 145 149 228 121 ...
        231 200  55 109 141 213  78 169 108  86 244 234 101 122 174   8 ...
        186 120  37  46  28 166 180 198 232 221 116  31  75 189 139 138 ...
        112  62 181 102  72   3 246  14  97  53  87 185 134 193  29 158 ...
        225 248 152  17 105 217 142 148 155  30 135 233 206  85  40 223 ...
        140 161 137  13 191 230  66 104  65 153  45  15 176  84 187  22 ...
        ]);
end
