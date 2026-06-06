out=sim("C:\Users\mert\Desktop\Code\tumsystem.slx");

image = imread("C:\Users\mert\Desktop\Bitirme_Proje\bitirme1\bitirmematlab\resim_resized_678e5c86b177b.jpg");

image1 = double(image);

% İlk 65536 elemanı seçiyoruz
data_resizedx = out.ScopeDatax.signals.values(1:65536);
data_resizedy = out.ScopeDatay.signals.values(1:65536);
data_resizedz = out.ScopeDataz.signals.values(1:65536);
data_resizedw = out.ScopeDataw.signals.values(1:65536);

% Vektörü 256x256 matrise dönüştürüyoruz
matrixx = reshape(data_resizedx, [256, 256]);
matrixy = reshape(data_resizedy, [256, 256]);
matrixz = reshape(data_resizedz, [256, 256]);
matrixw = reshape(data_resizedw, [256, 256]);

matrixx = matrixx * 10000;
matrixy = matrixy * 10000;
matrixz = matrixz * 10000;
matrixw = matrixw * 10000;

% 256'ya göre modunu alalım
matrix_modx = mod(matrixx, 256);
matrix_mody = mod(matrixw, 256);
matrix_modz = mod(matrixz, 256);
matrix_modw = mod(matrixw, 256);

% Round fonksiyonunu uygulayalım
matrix_roundedx = round(matrix_modx);
matrix_roundedy = round(matrix_mody);
matrix_roundedz = round(matrix_modz);
matrix_roundedw = round(matrix_modw);

%% Sütun Karıştırma
[~, column_index] = sort(matrix_roundedx, 2); % Her satır için sütun sıralama indeksleri
image_column_shuffled = zeros(size(image1));

for k = 1:size(image1, 3)
    for row = 1:size(image1, 1)
        image_column_shuffled(row, :, k) = image1(row, column_index(row, :), k); % Sütunları karıştırma
    end
end

%% Satır Karıştırma
[~, row_index] = sortrows(matrix_roundedy); % Satır sıralama indekslerini bulma
image_row_and_column_shuffled = zeros(size(image_column_shuffled));

for k = 1:size(image_column_shuffled, 3)
    image_row_and_column_shuffled(:, :, k) = image_column_shuffled(row_index, :, k); % Satırları karıştırma
end

image_row_and_column_shuffled_uint8 = uint8(image_row_and_column_shuffled);


%% CCPD Şifreleme

% Kaotik matrislerin boyutlarını tanımlayın
M = 256; % Satır boyutu
N = 256; % Sütun boyutu

% Step 1: r ve s dizilerinin üretilmesi
% r ve s, 256 eleman içeren 1D diziler olacak şekilde düzenlenir
[~, r] = sort(mean(matrix_roundedx, 2)); % Her satırın ortalamasını sırala
[~, s] = sort(mean(matrix_roundedy, 1)); % Her sütunun ortalamasını sırala

% Step 2: K matrisinin üretilmesi
K = mod(matrix_roundedz, 256); % K değerlerini [0, 255] aralığına indir

% Step 3: t matrisinin üretilmesi
t = zeros(M, N, 3); % 3D t matrisini tanımla
for i = 1:M
    for j = 1:N
        t(i, j, 1) = mod(matrix_roundedw(i, j), 3) + 1;           % Kanal 1
        t(i, j, 2) = mod(t(i, j, 1) + 1, 3) + 1;                 % Kanal 2
        t(i, j, 3) = mod(t(i, j, 2) + 1, 3) + 1;                 % Kanal 3
    end
end


P = double(image_row_and_column_shuffled_uint8); % Şifreleme için double tipe dönüştür

% Ara şifreli görüntü matrisi için önceden tahsis edilen alan
C = zeros(M, N, 3); % 256x256x3 boyutunda

% Başlangıç değeri
c0 = 128;
Pre = c0; % Başlangıç parametresi (örneğin: 128)

% Şifreleme işlemi (Dokümandaki Algoritma 3'ün uygulanması)
for k = 1:3 % Renk kanalları (R, G, B)
    for j = 1:N % Sütunlar
        for i = 1:M % Satırlar
            % Ara şifreli görüntü C'yi hesapla
            C(i, j, k) = mod(P(r(i), s(j), t(i, j, k)) + K(i, j) + Pre +256, 256);
            % Pre'yi güncelle
            Pre = C(i, j, k);
        end
    end
end

% Çıkış: Ara şifreli görüntü C
disp('Ara şifreli görüntü C oluşturuldu.');


[M, N, ~] = size(C);

% Nihai şifreli görüntü matrisi için önceden tahsis edilen alan
D = zeros(M, N, 3); % 256x256x3 boyutunda

% Başlangıç değeri: Ara şifreli görüntünün son piksel değeri
Pre = C(M, N, 3);

% Şifreleme işlemi (Dokümandaki Algoritma 4'ün uygulanması)
for k = 1:3 % Renk kanalları (R, G, B)
    for j = 1:N % Sütunlar
        for i = 1:M % Satırlar
            % Nihai şifreli görüntü D'yi hesapla
            D(i, j, k) = mod(C(r(i), s(j), t(i, j, k)) + K(i, j) + Pre, 256);
            % Pre'yi güncelle
            Pre = D(i, j, k);
        end
    end
end

% Çıkış: Nihai şifreli görüntü D
disp('Nihai şifreli görüntü D oluşturuldu.');

% Nihai şifreli görüntüyü görselleştir
D_image = uint8(D);


%% S-box şifreleme


    % S-box oluşturulacak boş vektörler
    sbox1 = zeros(1, 256);
    sbox2 = zeros(1, 256);
    sbox3 = zeros(1, 256);

    % Eklenen değerlerin takibi için setler
    sbox_set1 = false(1, 256);
    sbox_set2 = false(1, 256);
    sbox_set3 = false(1, 256);

    % S-box eleman sayaçları
    i1 = 1;
    i2 = 1;
    i3 = 1;

    % S-box1 için 256 eleman doldurulana kadar döngü
    while i1 <= 256
        % Matrislerden rastgele bir konum seçimi
        row = randi([1, 256]);
        col = randi([1, 256]);

        % Matrislerden alınan değerler
        x = matrix_roundedx(row, col);
        y = matrix_roundedy(row, col);
        z = matrix_roundedz(row, col);
        w = matrix_roundedw(row, col);

        % XOR işlemiyle S-box1 değeri oluşturma
        xorvalue1 = bitxor(bitxor(x, y), bitxor(z, w));
        xorvalue1 = mod(xorvalue1, 256); % Değeri 0-255 aralığına normalize et

        % Benzersizlik kontrolü ve ekleme
        if ~sbox_set1(xorvalue1 + 1)
            sbox1(i1) = xorvalue1;
            sbox_set1(xorvalue1 + 1) = true;
            i1 = i1 + 1;
        end
    end

    % S-box2 için 256 eleman doldurulana kadar döngü
    while i2 <= 256
        % Matrislerden rastgele bir konum seçimi
        row = randi([1, 256]);
        col = randi([1, 256]);

        % Matrislerden alınan değerler
        x = matrix_roundedx(row, col);
        y = matrix_roundedy(row, col);
        z = matrix_roundedz(row, col);
        w = matrix_roundedw(row, col);

        % XOR işlemiyle S-box2 değeri oluşturma
        xorvalue2 = bitxor(bitxor(x, z), bitxor(y, w)); % Farklı bir kombinasyon
        xorvalue2 = mod(xorvalue2, 256); % Değeri 0-255 aralığına normalize et

        % Benzersizlik kontrolü ve ekleme
        if ~sbox_set2(xorvalue2 + 1)
            sbox2(i2) = xorvalue2;
            sbox_set2(xorvalue2 + 1) = true;
            i2 = i2 + 1;
        end
    end

    % S-box3 için 256 eleman doldurulana kadar döngü
    while i3 <= 256
        % Matrislerden rastgele bir konum seçimi
        row = randi([1, 256]);
        col = randi([1, 256]);

        % Matrislerden alınan değerler
        x = matrix_roundedx(row, col);
        y = matrix_roundedy(row, col);
        z = matrix_roundedz(row, col);
        w = matrix_roundedw(row, col);

        % XOR işlemiyle S-box3 değeri oluşturma
        xorvalue3 = bitxor(bitxor(x, w), bitxor(y, z)); % Başka bir kombinasyon
        xorvalue3 = mod(xorvalue3, 256); % Değeri 0-255 aralığına normalize et

        % Benzersizlik kontrolü ve ekleme
        if ~sbox_set3(xorvalue3 + 1)
            sbox3(i3) = xorvalue3;
            sbox_set3(xorvalue3 + 1) = true;
            i3 = i3 + 1;
        end
    end

    % S-box'ları 16x16 formatında yeniden şekillendirme
    sbox1 = reshape(sbox1, [16, 16]);
    sbox2 = reshape(sbox2, [16, 16]);
    sbox3 = reshape(sbox3, [16, 16]);





    [rows, cols, channels] = size(D_image);

    % Şifrelenmiş görüntü için boş bir matris oluştur
    encrypted_image2 = zeros(size(D_image), 'uint8');

    % Rastgele sayı üreteci ayarı (her çalıştırmada farklı sonuç için)
    rng(1234);
    % Her piksel için Sub-Byte işlemi
    for channel = 1:channels
        for row = 1:rows
            for col = 1:cols
                % Pikselin orijinal değeri
                pixel_value = D_image(row, col, channel);

                % Rastgele S-box seçimi
                random_value = randi([0, 255]); % Rastgele bir sayı üret (0-255 arası)
                sbox_index = mod(random_value, 3) + 1; % Mod-3 ile S-box seçimi

                % S-box indekslerini hesaplama
                sbox_row = floor(double(pixel_value) / 16) + 1; % Satır (1-16 arası)
                sbox_col = mod(double(pixel_value), 16) + 1;   % Sütun (1-16 arası)

                % Seçilen S-box'a göre piksel değerini değiştirme
                if sbox_index == 1
                    encrypted_pixel = sbox1(sbox_row, sbox_col);
                elseif sbox_index == 2
                    encrypted_pixel = sbox2(sbox_row, sbox_col);
                else
                    encrypted_pixel = sbox3(sbox_row, sbox_col);
                end

                % Şifrelenmiş pikseli şifrelenmiş görüntüye ekle
                encrypted_image2(row, col, channel) = encrypted_pixel;
            end
        end
    end
    % Şifreleme sonunda workspace’e kaydet
    save('cipher_params.mat', 'r', 's', 't', 'K', 'row_index', 'column_index', 'c0', 'sbox1', 'sbox2', 'sbox3', 'encrypted_image2', 'image');

    % Sonucu döndür
    disp('Sub-Byte işlemi tamamlandı. Şifrelenmiş görüntü elde edildi.');
    