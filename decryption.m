%% S-box şifre çözme

rng(1234);
load('cipher_params.mat');

function inverse_sbox = createInverseSBox(sbox)
    % Verilen S-box'ın tersini oluşturur
    inverse_sbox = zeros(16, 16, 'uint8');
    for row = 1:16
        for col = 1:16
            value = sbox(row, col); % S-box'taki çıkış değeri
            % Ters S-box için giriş-çıkış eşlemesi
            target_row = floor(double(value) / 16) + 1; % Satır indeksi
            target_col = mod(double(value), 16) + 1;   % Sütun indeksi
            
            % İndeks sınırlarını kontrol et
            if target_row > 16 || target_col > 16
                error('Ters S-box indeksleme hatası: İndeks sınırları aşıyor.');
            end
            
            inverse_sbox(target_row, target_col) = (row - 1) * 16 + (col - 1);
        end
    end
end
    rng(1234);


function decrypted_image = applyInverseSubByteOperation(encrypted_image2, sbox1, sbox2, sbox3)
    % Şifrelenmiş görüntüyü orijinal hale döndürmek için ters Sub-Byte işlemi
    % encrypted_image: Şifrelenmiş görüntü
    % sbox1, sbox2, sbox3: Kullanılan S-box'lar (16x16 boyutunda)

    % Ters S-box'ları oluştur
    inverse_sbox1 = createInverseSBox(sbox1);
    inverse_sbox2 = createInverseSBox(sbox2);
    inverse_sbox3 = createInverseSBox(sbox3);

    % Görüntünün boyutlarını al
    [rows, cols, channels] = size(encrypted_image2);
    decrypted_image = zeros(size(encrypted_image2), 'uint8');

    % Rastgele sayı üreteci ayarı (şifreleme ile aynı başlangıç koşulları)
    rng(1234);

    % Her piksel için ters Sub-Byte işlemi
    for channel = 1:channels
        for row = 1:rows
            for col = 1:cols
                % Şifrelenmiş pikselin değeri
                encrypted_pixel = encrypted_image2(row, col, channel);

                % Encrypted_pixel kontrolü (0-255 aralığında olmalı)
                if encrypted_pixel < 0 || encrypted_pixel > 255
                    error('Şifrelenmiş piksel değeri geçersiz: %d', encrypted_pixel);
                end

                % Rastgele S-box seçimi
                random_value = randi([0, 255]); % Şifreleme sırasında kullanılan rastgelelik
                sbox_index = mod(random_value, 3) + 1;

                % Ters S-box'tan orijinal piksel değerini çözme
                sbox_row = floor(double(encrypted_pixel) / 16) + 1; % Satır indeksi
                sbox_col = mod(double(encrypted_pixel), 16) + 1;   % Sütun indeksi

                % İndeks sınırlarının kontrol edilmesi
                if sbox_row > 16 || sbox_col > 16
                    error('Hatalı indeksleme: sbox_row veya sbox_col sınırları aşıyor.');
                end

                % Seçilen S-box'a göre şifre çözme
                if sbox_index == 1
                    decrypted_pixel = inverse_sbox1(sbox_row, sbox_col);
                elseif sbox_index == 2
                    decrypted_pixel = inverse_sbox2(sbox_row, sbox_col);
                else
                    decrypted_pixel = inverse_sbox3(sbox_row, sbox_col);
                end

                % Çözülen pikseli orijinal görüntüye ekle
                decrypted_image(row, col, channel) = decrypted_pixel;
            end
        end
    end

    % Sonucu döndür
    disp('Ters Sub-Byte işlemi tamamlandı. Görüntü başarıyla çözüldü.');
end

rng(1234);
% Şifre çözme işlemi
decrypted_image = applyInverseSubByteOperation(encrypted_image2, sbox1, sbox2, sbox3);
decrypted_image1 = double(decrypted_image);


%% CCPD şifre çözme

[M, N, ~] = size(decrypted_image1); % Görüntü boyutlarını al
C = zeros(M, N, 3); % Ara şifreli görüntü için yer ayır
Pre = C(M, N, 3); % Pre'yi başlangıç değeri olarak ayarla

% 2. Adım: r matrisinde M değerini bul
i = find(r == M); % r matrisinde M değerine sahip elemanın indeksini bul

% 3. Adım: s matrisinde N değerini bul
j = find(s == N); % s matrisinde N değerine sahip elemanın indeksini bul

% 4. Adım: t matrisinde (i, j, :) elemanında 3 değerini bul
k = find(t(i, j, :) == 3); % t matrisinde 3. renk kanalı indeksini bul

% 5. Adım: Pre değerini hesapla
if i > 1
    Pre = decrypted_image1(i-1, j, k); % Bir önceki satırdaki aynı sütundaki değer
elseif i == 1 && j > 1
    Pre = decrypted_image1(M, j-1, k); % Bir önceki sütunun son satırındaki değer
elseif i == 1 && j == 1
    Pre = decrypted_image1(M, N, k-1); % Bir önceki renk kanalındaki son piksel
end

% 6. Adım: Ara şifreli görüntü C'yi hesapla
C(r(i), s(j), t(i, j, k)) = mod(decrypted_image1(i, j, k) - K(i, j) - Pre + 256, 256);

% 7. Adım: Pre'yi güncelle
Pre = C(r(i), s(j), t(i, j, k));

% Çıkış: Ara şifreli görüntü
disp('İlk piksel çözümü tamamlandı.');
disp('Güncellenmiş Pre değeri:');
disp('Ara şifreli görüntü C, başlangıç adımları ile güncellendi.');

% Şifre çözme işlemi için döngü yapıları
for k = 1:3 % Renk kanalları (R, G, B)
    for j = 1:N % Sütunlar
        for i = 1:M % Satırlar
            % Ara şifreli görüntü (C) hesaplama
            C(r(i), s(j), t(i, j, k)) = mod(decrypted_image1(i, j, k) - K(i, j) - Pre + 256, 256);
            % Pre'yi güncelle
            Pre = decrypted_image1(i, j, k);
        end
    end
end

% Çıkış: Ara şifreli görüntü
disp('Ara şifreli görüntü C başarıyla oluşturuldu.');

% Ara şifreli görüntüyü görselleştir
C_image = uint8(C);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% MATLAB Script for the Second Round of Decryption

% Görüntü boyutlarını belirle
[M, N, ~] = size(C);

% Nihai çözülmüş görüntü matrisi için önceden tahsis edilen alan
P = zeros(M, N, 3); % 256x256x3 boyutunda

% Başlangıç değeri
Pre = c0; % Başlangıç parametresi (örneğin 128)

% Şifre çözme işlemi (Dokümandaki Algoritma 6'nın uygulanması)
for k = 1:3 % Renk kanalları (R, G, B sırasıyla)
    for j = 1:N % Sütunlar
        for i = 1:M % Satırlar
            % Nihai çözülmüş görüntü (P) hesaplama
            P(r(i), s(j), t(i, j, k)) = mod(C(i, j, k) - K(i, j) - Pre + 256, 256);
            % Pre'yi güncelle
            Pre = C(i, j, k);
        end
    end
end

% Çıkış: Nihai çözülmüş görüntü P
disp('Nihai çözülmüş görüntü P başarıyla oluşturuldu.');
p_uint8 = uint8(P);


%% Satırları Eskiye Döndürme
[~, reverse_row_index] = sort(row_index); % Ters sıralama indekslerini bulma
image_row_reconstructed = zeros(size(P));

for k = 1:size(P, 3)
    image_row_reconstructed(:, :, k) = P(reverse_row_index, :, k); % Satırları eski haline döndürme
end

%% Sütunları Eskiye Döndürme
[~, reverse_column_index] = sort(column_index, 2); % Ters sütun sıralama indekslerini bulma
image_reconstructed = zeros(size(image_row_reconstructed));

for k = 1:size(image_row_reconstructed, 3)
    for row = 1:size(image_row_reconstructed, 1)
        image_reconstructed(row, :, k) = image_row_reconstructed(row, reverse_column_index(row, :), k); % Sütunları eski haline döndürme
    end
end

% Sonuçları uint8 formatına çevirme
%image_column_shuffled_uint8 = uint8(image_column_shuffled);
image_reconstructed_uint8 = uint8(image_reconstructed);


% figure;
% subplot(1, 3, 1);
% imshow(image);
% title('Orijinal Resim');
% 
% 
% subplot(1, 3, 2);
% imshow(encrypted_image2);
% title('Şifrelenmiş Resim');
% 
% subplot(1, 3, 3);
% imshow(image_reconstructed_uint8);
% title('Eski Haline Döndürülmüş Resim');
% 
% imwrite(encrypted_image2, 'encrypted_image.png');
% 
% % Çözümlenmiş (decrypted) görüntüyü kaydet
% imwrite(image_reconstructed_uint8, 'decrypted_image.png');
% 
