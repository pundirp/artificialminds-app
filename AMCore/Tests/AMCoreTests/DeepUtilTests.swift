import Foundation
import XCTest
@testable import AMCore

// MARK: - SHA-256

final class DeepSHA256Tests: XCTestCase {
    /// Bytes i*31+7 (mod 256), the pattern the digests below were made from (Python's hashlib).
    func patternA(_ n: Int) -> Data { Data((0..<n).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ 7) }) }
    func patternB(_ n: Int) -> Data { Data((0..<n).map { UInt8(truncatingIfNeeded: ($0 * $0 + 3 * $0 + 11) % 256) }) }

    /// Every length from 0 to 200 bytes: each padding case (55, 56, 63, 64, 119, 120 bytes...) against a reference.
    func testSHA256KnownDigestsForEveryLengthTo200() {
        let table = [
            "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 ca358758f6d27e6cf45272937977a748fd88391db679ceda7dc7bf1f005ee879 140d811b81973993df99b8b1742b383ab83f6f52bf7af850812e7bba02ff11da",
            "647674a296197442f518bcca323ec605dd8d098b2d4f22ee1fdcdd2bb753a189 b999f79c534a332dfb989ab78cda3d1967c16133ca1d668cf62737f8d768962f a7fed79902b79407088f9cc6584f7506f82d8be43dc419ff5ab1969dfdd245f5",
            "35a9838ae94607ca89c07791a9682ba4a7a4ac9a30f262439c067eeb64ae2ad1 13ce3403bf0ec804d44556f2fce6a75e4117680fb8791e7bc631bb7ef0d13550 4fb900ca3f5832fcc475b79bf07217bf0edfe9d39ea10f5cf624246ff68b47de",
            "1a4d14ade81567725e079c6fc24507fefef27d92c7ac4086d9f74b89ef2f0aa4 49e62c55d4996b5c5092f67f3ca52e954e37310cd3e07a25be69d3f1b8d2fd98 b1ea037a5a2028c5faa5eb98708424f1ac7896731528711341f236d8c19cabd1",
            "d255aafa782c787b223925cbe2cc9d234ee70cea08b951f0b0c0b3f8b82e0916 dc898e8ef5663ef7a22697ee877b3c4d62ac6f2a60d87187432172e46ece2cc4 4327538c6f8ae469aa369a03eddf44f38c784d258bbccb6e1a571adaa0ad9d9a",
            "45d2755c5c700f214e3422972d36e5de4416645f498926ac719fae09605c09f4 f087c7ff57988205ab8885ecbfca8a77c96e91b213bdaba91143fbcd62997713 b6ff0191041cc77b1ef514adaed53fdd247fd43221a629d3d7c91d14e21038a3",
            "df1d155105ed3fd5a96ac0cc8a03757b8b129af594f42415eb239a4b4bc75767 b8c31728a52aa1d6dc0c74c313c5920752a3e4b6aee9af80355626e46425d870 3d9862867e0f08fe66a4a8060f470d25cfb1dbf7705249bc343df0ae24aff0c0",
            "fbb90f5e6853482c6429452998cfd075da3a022b888fe1656fa06db254a5febd 8f98945d76a89645faec1fa8423320e1c667fe187010df451ec31aef07ac92bc e37502a8c138a926769fa31e1f8897d8c8ce9869acbc47a08228c10733bd4a7f",
            "534ed31261a5fa7479dfdf11a17fd67c54f97f709c8d0cbc7d6cede4250848ab 62394da95c50caab10618ac4b91e5855e5d6070fdbc4f3fcf236ad6131552a01 476f63083003ae90ee93820b6424e7fe7225295d1df672f1980cda7611c7525d",
            "c254534705c4b62acfdb7559129a2fe1f4a6357f29adb2ce0272a5850ec18779 44e10749b735119d2bb8a035ab9e80feaf2d70ff0cb4ff81009a7164ea7ef158 635d558662aa3a0a816409012f1ebddd3e97e5b47b104ce3cf2fa51eac6ba03c",
            "96c7f171376cadae5507a4e86f209ecae9803c573b4c12ce092cd3a406753ee0 5e5f9fa56d6337115e86a2508477e87c7d5296d0b0743ecfde2d0caeed2db37d 8e889f10b21cdd1b3ad72f740317a827d76e1b5b3f721e33c566f06d1deff8ea",
            "93462e85c42aa037bc727a8c283497594aa5c844f0e5bccaa52fec34dee9f44e 7eacf4e83a0c0f6a275d8638bb4139f57032be7f92faf18061ab123956e839f7 694e74e19ea404ce1fa456cd86a21805c1d5e3b9ddddac82049e1930f7916207",
            "1b0e5a6e99cf2857502ea95e3c9fd8623a7b97c736d2a3ea51007cc8f4e4459d 1de539554304369f30c38f449ff784bd5631da1c116826ad6bf9eb941b4def8a 919d8c7274eabf2f23564d1ffaff05432563380a336ad020c475ede6f8e758db",
            "4673c1ba5e3149dc9378b6991aad7fc5b9eea309128de482e41a4a26b1014253 0069ba1486c68c9d9b6696145417e15d575490572a589cb90295d1d646ab168d 713465c48d1af54b1ec09afeb0ff1d2c1d903e2209e6456cb1bb406feadbdadd",
            "d59b89452cfe95dea27e9ceb867031c0d1b009b7a34f7f9579033de9fb1b7025 cb2918c166fc0ce29240404ded678790ec1ed1081a44451b12db86af947409dd c6c2394c8738d718c9267fa44a604af1730c3eee5b49206eb0b3afe51fb9094f",
            "70e67c7bb6676134b17de565343d978e42a4d9c451081b52dd7305d39db8998f efe965a979e8ea0af2bc644f948b5d9ff44aa32c9ef16696e7c39b43bd34eccc 0b87b79f91e5d8b08a2b987530d2661a815cb36051d1d9de643d9b77f8b0000d",
            "dfdea792658d9e37734453208d20a69207f91e45b38ba9fb35d6a855cbcaa859 133936d4a4bdf0845e1a7f6eec060132a2b4f9ca028e891cc9d491f588cdf0a5 9482749d4936c40304ce3449d92fd738a8bb2919dcfb63ef738a19e3a3b01d04",
            "ef91e8e4033ca1960bfd6b772d4992f661954e6285ec81c8abe8d89e2fc8a04a 56d20b3f0c9a4610c8f555349d5a1acbd77f4ae92e3e1052562e1df97c1831bb 6018db3f8d14f3b05f0ca750fd780750808dd09a23128cdd80a81251b2c5d519",
            "c802146d5788fb540fbf29d8ff485730ad10f4f13b78961c032e78691b582647 8aa994584139d128848eeebc4e815639ba5ab6e6e39574195a63ac4f14f7c43b ad574708f75c044c9b85de64cb568ee7711ff4f36448c6242f053ba8f6cc2b63",
            "5b46e502092be01b1100193e089fdda95638c12e19a1d24f308eb2c3d3ae849d b077ebeb8236a3aadb7f9f3fac9bf78df7e2ae0e8ca49d19f36914c66c2421ea 52c10381fbaf5149f1c9a1df701baea05f74df32b80fa073943df58b61942ca2",
            "0cd53cd7093df4c301a67b8072a805e69508d9336a4a237f760dd989994fe7a2 e8e5a95dd7d96e970954472cc2ed73edca2c48c710048b858c31996ce769a382 8a670c7c037c3947aa18d2a2a717c1814a210f51ea22138c5bc43d5e09f63db7",
            "280ed3e8ff1df845b2e7dfe6ac6cee817bef20e783cc65abc41b818b4d2fe076 c6ab9724ade5b6a7a1edfffb12f3aa9181351355af8fd08c919952ad211339dd 788367c73c7ddf4c53f65e68cc0d943e6227ab55b0e78ba63ace822b1c6301c0",
            "c24f29299c40d868cd7b1f5de6af00827b1a8454ed22256f8fad0a23651d8cb3 978d3882da4335d999565e8f6a1ad3c67d05d13200305ca88b71c15a6e3e85c8 73205e7093c6b53b335bcedba2eeea7ae1f9d2fa189709ff17c2c70b11c758b3",
            "0bc9554f0d0db189aedc00e391072ca3f9727d8b00b83fb701f0569066c01ffa d9c27945a73a9005b52f13594479b695ed1c4e96f764e62a19ea2e32af9b44e5 b4d079c3da387729008e096f129032366ba3b1b13f07c57352afd083824d1de9",
            "9c6db2e3af616bebc9de6e90f9d1be29621157db8a0718aa2fe36d84fc451f87 5289296269eaf1e62e77cff45f520309cb0a5d5ac7290e09be5714cb3602ffb2 7bf9fa01704b1fc3a5aedb1cc286a29f2c1f380a6ef5c50f6e208e8e86b34b01",
            "56b127f7acfa1c21854e9f44179d88588f68be841c0dbaba735f65f94ba42207 c30425ba5122022f0cb5f2b85fddfff45900e6e7f3bc4a064fa5bb771a3fc288 2b5636493c358e72d577ce8afbeb79e6757c188a6fd31d029a2821e85542833b",
            "677f8cc982301dc75b9b988799379e69b7b676b117d886466692081cb33c0bc3 9f419c1f641a930b61e7861f11c3dd716bc05991a072efb8b5bbef7436d19aa2 b26499a826b8b46533c2d582cd456c0c3ef988e52c4f2af931b44baaf18de26c",
            "2cbbfa85a5052ffdf904ef426414e11201bf118874ace71e173822b1f037d38b 5ee37ccff83bb4c9590fbb0ed39bbf48cabcbc5af621793c3bde3140c24e805d d148a9b0b08ada1301de8deaf952ed6d9ef8722928d57d2dc6104ed4eb3a1a47",
            "a73b761738961969a2dd7b875bdd38fcd0b1abea466bda5872f5bf1de8511d84 210e074eadded47ed7cb727d9748bd14cafda623bc6947cc1e6302688da64d22 a305fec92849b9c0765508d5010aff39ff3126e4ff4e10072199d8c02ce8defe",
            "ad5d8afb4c5cebec996abb96f7e9a1341c4b30db6d105dbb081d98454cfc7a6b efec7be79a6481cece434f8b463bc7800d10b8208c93b4fcc8c71f7f6701f71e 61208160d58e9662571cda06cb9714095edf50393caee99cb75c5a26f488e19b",
            "2510bce9f3bed86186f4a98def953dad75bb13a89356426603a22f81c9ea5768 25430c9c296d09c08f26d7efd74da726e8b705275e7a212a1fbf9d611c54c84f 087ae647d38e728654b8d64960b8b59f31e46f98186f36e2e6a87e9ff6a6418d",
            "faced2ae498e7cce764c5f3c6a59610ec089b9d8ab67a2f81c1fca0b4403934e 9d362998ae54695e7f832df638a353822f1283a49118f908703fdb0803509424 d8c1f906be7970fa1b45890c5b45f94564ce77dd02bdb8cf0b869ca0afaa89e5",
            "d6c2773235f3785b4cf0f2b11861675cfd7f2a033ae69df9009cce1a787188b7 15218c39030268e3258c9d4a8d3f284885a3784d0a0eb64d0e3ff99630457198 c0744ab5ad80d3d6b460729c98230900a31d8c458ea5b462c79ed8a255e230a4",
            "717c23feab1f6a3a42269fc90b88799a1634028b67423f14b8602498bb952546 c22e490daa445fb2fba44278c022df135310fd278cabca4ad7919eddcccd1dce e074ec684ae30cd662349906698baedc326789d9048ddd3dc1d43c6fcd5ab215",
            "52b5aad34021e9763bd2f719103edc8792bbf1250064eaaeab3b618cb31f1605 e571c2a147c1eceec5dd8b6aeb1889aae50ea41b623d3026abc665acff5201f9 23741790d156ecb2e1f43040faf528c96695945ff60b140c017b18137ca88888",
            "b9eeabc1150408b0798f41474ca2631a1e1d21d596db4420f3e23a2e05b3d9e3 5d996879165390ac46419c0d499872248af518d37f368517d601e9404dd4e543 49b9f17a7f3c6d94ae8b82ae9f94f367750c2c96b5b3e512c0c70cc818caf741",
            "189fbfd57dd81e95f3328c00adf69cc226c6c6081b21dc12f60ee1505d8d966c 28ff771381251bcd442093a809a61095f53d6b83b7df9e59d142570bfc2a2835 fe47c5a8d830476f3857f334a8a6d25f51270b9ab6f5d6dfaf5cb87b57c7aa91",
            "dd1413178fb627f9abbc041ffe39c44aa7aaa0e2e6d2ca5c4528ac7073a2da45 a65c92dac124062d0ab951a42773cb04fc98d1d4bf8897b176f8cff3509d379e 6f184b6619128e865ecb2b3ea96c03d461f0664d87689480988dbee53a449161",
            "81a8edf98294aab58cd1624aa4eca96e7f12de7de41005d08a5dc160a3c66ed6 acb4c84cb17d887b3411a138a357b52be28f487418f65a0c5dc3b11a1337ec6f 0d6a9d84e67cb35fb772c46763b46b72e229b5f76663c5ed53343424775ad100",
            "af7b162f08dae5e87b4008e21010c646a576e3372d6814edd32f9d01949deca9 e96230c1485dd2e36f02f30932b0e2acf725283090cfdd8c58fce6bf523edd26 3d610547d68216dedf7435a4fb6260353911f6b3fd3f18805ddb8be285d726fe",
            "1f80156a804cb7862ad113e8200e9d74499723e7c7854d5f48776d3148e09656 614571410beab3df68d50132a341d338575653da8374c630441bbe380b9b3136 d728ad2179214f0cb2b01d264d8b7fb26893e310599d5d419c7a9f92ca293664",
            "893ef3f88cf4382f5d660f694b6b4213960adffa842aca38988fcbc7ea5b58dc 2a4c07c863a78da189481963834179ff348b51630ccf098b923d871ff748403d 5ef8fed0986749855f87f2125e13fe813d9c1428ef0ef36bf49395b53d14c85a",
            "5aa67f561ca036a72db939b4d4b14975505f08fc1564036822a1639a5b09dfb8 192409cd280e14b743642ad1343fbd3e82d9305de72c078117745a679210cc3d cc548ca2dec1f6fe4f58b2e27aa9c7521607df1130d140b55a4dad0665302356",
            "81e89a7b2911aaa7795f9e3d4910cb47d6cd2b00d83b8399481527261a1a7519 1c7c3b5eee94d4fa8b41754b89153e50491838d0d3e49b0273d6f12cae12e387 18769e5eba4eee253e84312bf5b108061fb60c21fa952447245a577eae6795fd",
            "a5410f75af642052ed7e8e414b61953227f4d8a3faea3422c35ad4a5baacf4bc 764f3f0931be1a7d79b3b1e18778ee744d6db830e61e738b5910efe3dd0ea7d6 888813803b4f71323a995835cfa5cce686bd14801a08b3471e953d4fe017e4f1",
            "8dc4c3808177a1929f7a7bbb69357dc0df4ddd4f52982df5557e1620d67e63ff c24b158fded40acdd875625ecbf3733ac2056516bf20a20c920404d4ca720ba6 3e28a29dd0249f4b8b9c78d1a497b28885bf4b69ee8fcdc6b6140987d6b76dc3",
            "2e9719b2d7aee22146160956be7fdd6f0e5bf58763699d4971b26308b5d3cdc0 97e1f04b02430b9fdfccbbe14b4cd2c6bea1d429b5677616a34f49877acf89da 39c1c0b83952c4c9a81acce56a0f0e986a7836fcfdf390d7928d8ed577874a03",
            "c6f81b97015569f181442f8f2fc1e9e8ed5ee70fc1a49b43f8b8a26d0b5f4e02 7e94c204a36634c4ae4898af321f156bfbab00f77ae0a7e4ef0bbe80702219a4 954a89c22379c8c8d3873d7629d999b17c20a918a58df017d46ea4dbacd82cab",
            "8e199690f08da68d684a89e782ecb9523b6f7eba20503f4f85307cf090cba03c 382cce968006fb1bd57dd434379c2790c79cbb4f19c609aad9707de281d01d94 e234bd7ecd628ba3c190456fb3f141688fe5d2f976bff6618795f4e5ff07cb35",
            "ee9795ce4f78e8f8d8b7313ce5d4cd84ed1693be41c84577aabc694394189093 065c1162967d3008f738862862fc01f6e63cc8eecc0849d9c278e5153c19dabe f90d15274890783e79d539fb16aa05e68ab17ee1d4099228da2d80de19f20c49",
            "5eab0cc7b2b5916cc393889854d7cf4d652fc12dec49973113c9d8e4332197fa 167cbf48d12d456d6e73518b2ba5bf2e05469e0f476e5d686ed219cd646c7059 aab839f6ef544fa4971d0d5cd61dd73ec9ea579f151f3286cc07d533ad6a94f9",
            "c758ac549754ad18f07c4931a2d4d394e3d7c7de7ef425bb12ee98760106189c e7fe3f3b7086034969d4cfa1b4a947de66fdb678434060d325f83b96dfa4ec7f bcaaa9fd348b72ea8969c4adb5fb2575294f7b8c813e2ecabcb673893fe3dc22",
            "c10579c01a89b262354304ee97601d57873b3a30cb8406edac26d1aa98991a2f 10727de87d2773a7b679208004ee59140677e031f89222631697b6202abb22a7 6f87b1ec31c9d8070900ad975750c72deb9b0da38afe4f45c4bba4056ad9f0fd",
            "348b680dda703d4d84492be7a7d82834bd11879d5cd5f956b9decffc1ec0916d 10b51fe27d295be662888ffc1a0fbe54e7da565d7e1dadce6ef9628f6bafe7c0 2c3f74fd4ef37e37c3067bd6263312b75d125787a40ace171e2e9c4972c68bb5",
            "760c827884597d1716dea31d80458b9fa8a28868e8d2509291b946acdfa8e9cc e261ba3883fddb02e67bbbbe432b0dd3d4a9ad3c7107411e7d1abccbc55654d4 71e03269e0f4b5c35d0312e252c0bb1dd9822caad1cec6f9c0b9f29631b20eae",
            "d978b218e592e3901597ccd781df344254433ba7c7087c8c785d25d764072ef5 2908cac0b21b0b76a53932712fb52ad0f5fd00a7bb8dcaa25764002101915774 0f4555a9609cccbf2f1df0857ab09e94546b4a66f71f062445311aaf89e4f0aa",
            "353dc2015e200bcb38eba6890db85c611a905540b69392c342ac6d8fc7243302 2693c62048824b3a7a42b36d20357f870f596b6191b7da05f79bed83ce94b45e 6980341780cf937954bb988f607405ae321358ba7cffa8128d87007ec13b751a",
            "55d7b8b6e738d95dbddacca9defc117d0276e376d0dd8bb130811240125fd53d 80384da4a0b9c37887b9b3940b432eeb8a8913600f099ad32d067507beb9948c 95d7d8ea38bbb219339ce00ae1dee1b13c6841afb37348b0675544279016e479",
            "d2ab9c5ec6076dbe44b91add6a27c605d8e9fddaca350eb36a187acf9bb3f633 701d3dae8ec02f216f73e60ac46490cb945ebe91965993789fa11d2c5d7694ed 58df018f5b17dbfc0f27e2f3e60c0118dfd1f537b2fdefb1140640f1050410fc",
            "a1b11dc013e81f62b32567b312ec7984d376d9b1e87e035b221c9cadd400d815 deeb81ef7d9ccfc4f0f418d3f9c411f839bc1837bab857025ef8da84fc55d442 b5bb851176acd354716bc554fd63368128d1d91310fd93bf6aa6334feb390cc6",
            "51a698ddb018a6410222c2fe140a22a7acfd0e13e60331a047adcbf64a6356a5 bbc9e4ba37b293a192591d17e121550d69b06f182093314ca7acc9070b5d818d 5ed34fa086dc6f3049923925507962e846a16346c34415ebcc97621e2a20d88a",
            "a0687018a48993fa01699bfd35af7ad7722645db72db8cb992ea29879f1f469a 3fc9f2e46a8dde9185fd546c4082719cd75ded2723835be16a07e61b1dea1595 96a39fb1d3018e525607a20559aacfb53c34bd696a88bb7fbfb065875977760e",
            "aa364f12dfc6c201c5f78d9a8a443ebecd8d4b90421b08c05981bbb43942c8c1 e73dba66ee63c61be311dfee970a0961d6cc2e6ce0693f8f15a3b6d8446cfdc3 341fc71fe02af0dccfc000c98b2854bb4835ecc859d39f31ffccc4ddd90d1d21",
            "31767f2adc750b961da57e02a8575f2641e2d140f7ec9cabc517bcb7a082caee b245f5216fb8ecd0ddffa1110e8b6ee47e9f74c80bab89d711809c2131852104 2a30958d124d569d0a4832c608c772181557edbae684ff368be6592d3bf500c7",
            "6e3a9b4ecba7af3a46e4f5c90fe02c99b5715144444b38049a42ac8313b30346 87746ac61c76c535aff44356de173c446cae1a259ea678f42af728c00b9aa287 151bb57a34c56ebe1cedf644d582ffec3532070505fe967aa63c37b37b434800",
            "a2aca24f9f32c28f1c2580638ae3f51b2d783dfa852da6e199330ecc0b4f392c f8ae280945ac9ea24e9c504cae1644d7407f9550f8925ecee28b4aa8e92f80e7 562ff0b26f1e0550607ac75443bff2c5db789a3609873d973f5754009f283e91",
            "80172f9659721c154f8ca4c13a2d8ecd4d3fdf68ee253310aaf043da815aa88d fbcad5d972e2f0f5cd8b088ee7f1620163668962f5603485971fd6e93a171fc8 44cae5223d431caed4a9e32271d6abf17c3f2f4abac45fcdb48a99fcc6072a09",
        ].joined(separator: " ").split(separator: " ").map(String.init)
        XCTAssertEqual(table.count, 201)
        var failed: [Int] = []
        for n in 0...200 {
            let d = patternA(n)
            let got = SHA256Hex.portable(d)
            if got != table[n] { failed.append(n) }
            XCTAssertEqual(SHA256Hex.hash(d), got, "hash and portable differ at \(n) bytes")
        }
        if let n = failed.first { print("DEEP sha256 wrong for \(n) bytes of pattern A (\(failed.count) lengths wrong)") }
        XCTAssertEqual(failed, [], "lengths with a wrong digest")
    }

    func testSHA256LongerAndSpecialInputs() {
        let cases: [(Data, String, String)] = [
            (Data("abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmnhijklmnoijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu".utf8),
             "cf5b16a778af8380036ce59e7b0492370b249b11e8f07a51afac45037afee9d1", "NIST 896-bit"),
            (Data((0...255).map { UInt8($0) }), "40aff2e9d2d8922e47afd4648e6967497158785fbd1da870e7110266bf944880", "every byte value"),
            (Data("The quick brown fox jumps over the lazy dog".utf8), "d7a8fbb307d7809469ca9abcb0082e4f8d5651e46d3cdb762d02d0bf37c9e592", "fox"),
            (Data("\u{DC}n\u{EF}c\u{F6}d\u{E9} \u{1F600} \u{4E2D}\u{6587} \u{5E2}\u{5D1}\u{5E8}\u{5D9}\u{5EA} e\u{301}".utf8),
             "c636090df5ed23fe4d4e449bc71e125de77717206d6303c8f6f45636011531af", "UTF-8 text"),
            (Data(repeating: 0xFF, count: 1000), "b4f73dff046400b76728ab32619e3d89e00132653725f660c62ab9fca975b372", "1000 x ff"),
            (Data(repeating: 0x00, count: 1000), "541b3e9daa09b20bf85fa273e5cbd3e80185aa4ec298e765db87742b70138a53", "1000 x 00"),
            (Data(repeating: 0x80, count: 64), "1df1b7ce1fd8fcbe20cde61646875e54fe38d8945ea7911afd59e025cc520a68", "64 x 80"),
            (Data(repeating: 0x61, count: 1_000_000), "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0", "a million times a"),
            (Data("e\u{301}".utf8), "bf12767b0f2a56b2190075bae8169f656e3ce8d6357d4aff184bc6c7ea48f9f6", "awkward text"),
            (Data("\u{1F469}\u{200D}\u{1F469}\u{200D}\u{1F467}".utf8), "81e8a05f6e8a541e34130a4f0d1e6f05319bc810f6c1df9d3f03bbb40c1fb3cc", "awkward text"),
            (Data("\u{05E9}\u{05DC}\u{05D5}\u{05DD} \u{05E2}\u{05D5}\u{05DC}\u{05DD}".utf8), "5fdd1afb5cef74cd5b28d3e00fd12a2b638cefdc0642b99eb82822924713faca", "awkward text"),
            (Data("a\u{200B}b".utf8), "8df62aef5f92e4c30c0c938497f55f60078c361a476e7e0448485194ad79f884", "awkward text"),
            (Data("line1\r\nline2\r\n".utf8), "4ad3ef64dfb83f7a8f789bce6f30cc1f8d18491b14db4c875309b150d2a7d213", "awkward text"),
            (Data("\u{FEFF}{}".utf8), "aa25e978046d680ef8740d837e6de5bc1e2a2dc6089dbda1012544b538d53f65", "awkward text"),
            (Data("\u{FDFA}".utf8), "2957b6040008f134787774b121257159de6365ead7a400aaef33a0224ba96fb0", "awkward text"),
            (Data("Z\u{351}\u{352}\u{353}".utf8), "838619ce5bc037e13abb4db4d52b0f452cc33d16f5d99aba8eded7fc2a171996", "awkward text"),
        ]
        for (d, want, name) in cases {
            XCTAssertEqual(SHA256Hex.portable(d), want, name)
            XCTAssertEqual(SHA256Hex.hash(d), want, name)
        }
        let b: [(Int, String)] = [
            (255, "72d343c3ece4582e52a0c3548478b117f039566830c5335815b6cf112254d1f4"),
            (256, "2a1348dadc1643aef623ab56117cfecea17b5682c954c117a8882f6f4a140e5d"),
            (447, "60733dca4812d1421ab4244efec592bd6a019f2a5a78151ac8e896b38dd319fa"),
            (448, "5360b15dc7194f8d82d125350f9280d723037b19fdaad4d4349b45fee8ab8601"),
            (511, "7bbaa93d4c4820371a95b0101f60cb3de4fbf6759e9f89c03194b408fb91836a"),
            (512, "68dd724992aec10b0cd1bcbf65dd2749aa15473ad67f3105b8b499ce9848c9fb"),
            (1000, "aae901263772f9ba750df0359be4edb3381b30262964be552bf5b96e33e6a903"),
            (4095, "f6f0cecd77426ca37494647b61eee5385e05df161abd44b294814a4aba3ebc5f"),
            (4096, "f3cf53da90c39267afff2bd8177130e75e9064d1a0991ae7482af53c71d295ec"),
            (4097, "ce3ae84d2730e18004540928d542fcca92e9cc500357394b2577fd59635c4caa"),
            (65535, "1ffd25b4f44065eecb87ef6437ed56b82d11563497a8c65c91677d99fbce7e00"),
            (65536, "59deadead6d350935bdc9d61a6ce32623022b60d9f9596382d1e7ff153bfc9ad"),
            (100_003, "6b0f1fe24fbcc34b844600ce67a0a8eb11480350054480434d021a5862ebc1e2"),
        ]
        for (n, want) in b {
            let got = SHA256Hex.portable(patternB(n))
            if got != want { print("DEEP sha256 wrong for \(n) bytes of pattern B") }
            XCTAssertEqual(got, want, "\(n) bytes")
        }
    }

    /// A slice of a larger Data (its indices do not start at 0) hashes as its own bytes, and many threads hashing at
    /// once get the same answers as one thread.
    func testSHA256OfSlicesAndFromManyThreads() {
        let whole = patternA(200)
        let slice = whole[37..<150]
        XCTAssertEqual(SHA256Hex.portable(slice), "1698bb47ff4bbd4df189cd7e3e9f65c8aa3f380c4f0ac4578a50abb8abc7569f")
        XCTAssertEqual(SHA256Hex.hash(slice), SHA256Hex.hash(Data(slice)))
        let inputs = (0..<64).map { patternB($0 * 97 + 1) }
        let serial = inputs.map(SHA256Hex.portable)
        let results = DeepBox<[String]>(Array(repeating: "", count: inputs.count))
        DispatchQueue.concurrentPerform(iterations: inputs.count) { i in
            let h = SHA256Hex.portable(inputs[i])
            results.set(i, h)
        }
        XCTAssertEqual(results.value, serial)
        for h in serial {
            XCTAssertEqual(h.utf8.count, 64)
            XCTAssertTrue(h.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }, h)
        }
    }
}

// MARK: - JSONValue

final class DeepJSONValueTests: XCTestCase {
    func decode(_ text: String) throws -> JSONValue { try JSONDecoder().decode(JSONValue.self, from: Data(text.utf8)) }

    static func number(_ r: inout DeepRNG) -> Double {
        switch r.int(0...7) {
        case 0: return Double(r.int(-1000...1000))
        case 1: return Double(Int64(bitPattern: r.next()) >> 11)            // whole numbers up to 2^52
        case 2: return Double(r.int(-100_000...100_000)) / Double(1 << r.int(1...20))
        case 3: return Double(r.int(1...9)) * pow(10, Double(r.int(-300...300)))
        case 4: return r.pick([0.0, -0.0, 5e-324, -5e-324, 1.7976931348623157e308, -1.7976931348623157e308, 2.2250738585072014e-308])
        case 5: return r.pick([1e15, 1e15 - 1, -1e15, -(1e15 - 1), 9007199254740993, 4503599627370496.5, 0.1, 0.2, 0.30000000000000004])
        case 6: return Double(bitPattern: r.next() & 0x7FEF_FFFF_FFFF_FFFF)   // any finite positive double
        default: return -Double(bitPattern: r.next() & 0x7FEF_FFFF_FFFF_FFFF)
        }
    }

    static func value(_ r: inout DeepRNG, depth: Int) -> DeepJ {
        let leaf = depth <= 0 || r.chance(0.45)
        if leaf {
            switch r.int(0...5) {
            case 0: return .null
            case 1: return .bool(r.chance(0.5))
            case 2: return .num(number(&r))
            case 3: return .int(r.int(-1_000_000...1_000_000))
            default: return .str(r.string(deepTextParts, 0...10))
            }
        }
        if r.chance(0.5) { return .arr((0..<r.int(0...5)).map { _ in value(&r, depth: depth - 1) }) }
        var seen = Set<String>()
        var pairs: [(String, DeepJ)] = []
        for _ in 0..<r.int(0...5) {
            let k = r.string(deepTextParts, 0...6)
            guard seen.insert(k).inserted else { continue }
            pairs.append((k, value(&r, depth: depth - 1)))
        }
        return .obj(pairs)
    }

    /// Generated documents of every shape (nested lists and objects, every kind of string, numbers from the smallest
    /// to the largest double) are read exactly: the same kinds, the same strings, the same numbers.
    func testGeneratedValuesDecodeExactly() throws {
        var r = DeepRNG(0x15_0A_2026)
        var bad = 0
        for i in 0..<800 {
            let v = Self.value(&r, depth: 6)
            let doc = DeepJ.obj([("v", v)])
            let got = try? decode(doc.json)
            if got != doc.expected {
                bad += 1
                if bad == 1 { print("DEEP JSONValue case \(i) read wrong: \(doc.json.prefix(300))") }
            }
        }
        XCTAssertEqual(bad, 0, "documents read wrong")
    }

    /// true and false are bools, 0 and 1 are numbers, "1" and "true" are strings, on every platform (the comment's
    /// promise: the same behaviour on Apple platforms and Linux).
    func testBoolsNumbersAndStringsStayApart() throws {
        let v = try decode(#"[true, false, 1, 0, -0, 1.0, 0.0, "1", "true", null, "null", [], {}, [null], {"": null}]"#)
        XCTAssertEqual(v, .array([.bool(true), .bool(false), .number(1), .number(0), .number(0), .number(1), .number(0),
                                  .string("1"), .string("true"), .null, .string("null"), .array([]), .object([:]),
                                  .array([.null]), .object(["": .null])]))
        // Accessors answer for one kind only.
        for x in v.array ?? [] {
            let answers = [x.string != nil, x.double != nil, x.array != nil, x.object != nil].filter { $0 }.count
            XCTAssertLessThanOrEqual(answers, 1, "\(x)")
            if x.object == nil { XCTAssertNil(x["anything"], "a subscript on a non-object answered") }
        }
        XCTAssertNil(JSONValue.bool(true).int)
        XCTAssertNil(JSONValue.bool(true).text)
        XCTAssertNil(JSONValue.null.text)
        XCTAssertNil(JSONValue.array([.number(1)]).int)
    }

    /// Numbers at the ends of the double range are read; numbers past them never crash.
    func testHugeAndTinyNumbers() throws {
        let v = try decode("[1e308, -1e308, 5e-324, 1.7976931348623157e308, 123456789012345678901234567890, -0.0, 1E2, 1e+2, 2.5E-3]")
        XCTAssertEqual(v.array?.compactMap(\.double), [1e308, -1e308, 5e-324, 1.7976931348623157e308, 123456789012345678901234567890.0, 0, 100, 100, 0.0025])
        for text in ["[1e400]", "[-1e400]", "[1e-400]", "[" + String(repeating: "9", count: 400) + "]", "[0." + String(repeating: "0", count: 400) + "1]"] {
            _ = try? decode(text)   // refused or read, never a crash
        }
    }

    /// .int: a whole number given as a number or as digits in a string; never a trap on any double.
    func testIntAndTextFollowTheirRules() {
        var r = DeepRNG(77)
        var doubles: [Double] = [.nan, .infinity, -.infinity, .greatestFiniteMagnitude, -.greatestFiniteMagnitude,
                                 .leastNonzeroMagnitude, 0, -0.0, 0.5, -0.5, 1e15, 1e15 - 1, -1e15 + 1, -1e15, 9.3e18, 1e19, -9.3e18]
        for _ in 0..<5000 { doubles.append(Self.number(&r)) }
        for n in doubles {
            let v = JSONValue.number(n)
            let whole = n.isFinite && n.rounded() == n && abs(n) < 1e15
            XCTAssertEqual(v.int, whole ? Int(n) : nil, "\(n)")
            XCTAssertEqual(v.text, whole ? String(Int(n)) : nil, "\(n)")
        }
        for s in ["0", "7", "-7", "0042", "123456789012345", "", " 7", "7 ", "7.0", "1e3", "0x10", "1_000", "\u{663}", "\u{FF17}", "seven", "--7"] {
            XCTAssertEqual(JSONValue.string(s).int, Int(s), s.debugDescription)
            XCTAssertEqual(JSONValue.string(s).text, s)
        }
    }

    /// The same whole number is read the same way whether the index writes it as a number or as digits in a string
    /// ("bytes": 107248 or "107248"). A number of a quadrillion or more is refused as a number (it is no real size and
    /// could overflow a sum), so it must be refused as a string too: today "9223372036854775807" is read as Int.max,
    /// and adding it to any other size traps (see DeepIndexHostileNumberTests).
    func testStringAndNumberFormsOfAWholeNumberAgree() {
        var r = DeepRNG(4242)
        var samples: [String] = ["0", "1", "-1", "999999999999999", "1000000000000000", "-1000000000000000", "9007199254740993",
                                 "9223372036854775807", "-9223372036854775808", "99999999999999999"]
        for _ in 0..<2000 { samples.append(String(Int64(bitPattern: r.next()) >> UInt64(r.int(0...62)))) }
        var smallest: String?
        for s in samples {
            let asString = JSONValue.string(s).int
            let asNumber = Double(s).map { JSONValue.number($0).int } ?? nil
            if asString != asNumber, smallest == nil || s.count < smallest!.count { smallest = s }
        }
        if let s = smallest { print("DEEP \"bytes\": \"\(s)\" reads as \(JSONValue.string(s).int.map(String.init) ?? "nil") but \(s) as a number reads as \(Double(s).flatMap { JSONValue.number($0).int }.map(String.init) ?? "nil")") }
        XCTAssertNil(smallest, "a whole number reads differently as a string and as a number")
    }

    /// The same key twice in one object (a merge gone wrong) never crashes, and is read the same way every time.
    func testDuplicateKeysAndDeepNestingNeverCrash() throws {
        let text = #"{"a": 1, "b": [1, 2], "a": "two", "b": {"c": null}}"#
        let first = try? decode(text)
        for _ in 0..<5 { XCTAssertEqual(try? decode(text), first, "the same document read two ways") }
        if let a = first?["a"] { XCTAssertTrue(a == .number(1) || a == .string("two"), "\(a)") }
        // A value nested 100 deep reads; one nested a hundred thousand deep is refused or read, never a crash.
        let deep = String(repeating: "[", count: 100) + "\"x\"" + String(repeating: "]", count: 100)
        var want: JSONValue = .string("x")
        for _ in 0..<100 { want = .array([want]) }
        XCTAssertEqual(try decode(deep), want)
        let deeper = String(repeating: "{\"k\":", count: 100_000) + "1" + String(repeating: "}", count: 100_000)
        _ = try? decode(deeper)
        let deepest = String(repeating: "[", count: 200_000) + String(repeating: "]", count: 200_000)
        _ = try? decode(deepest)
    }
}

// MARK: - The message form

/// The About page's own script (site/about/about.html, checkEmail and checkPhone), transcribed: JavaScript strings are
/// UTF-16 code units, `\s` and trim() use JavaScript's whitespace set.
enum DeepWebsiteForm {
    static let space: Set<UInt16> = Set([0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF]
                                        + (0x2000...0x200A).map { UInt16($0) })

    static func trim(_ s: String) -> [UInt16] {
        var u = Array(s.utf16)
        while let f = u.first, space.contains(f) { u.removeFirst() }
        while let l = u.last, space.contains(l) { u.removeLast() }
        return u
    }

    static let emptyEmail = "Enter an email address, so Pundir can reply."
    static let badEmail = "This does not look like an email address. An example: name@example.com"

    static func email(_ raw: String) -> String? {
        let v = trim(raw)
        if v.isEmpty { return emptyEmail }
        let at: UInt16 = 0x40, dot: UInt16 = 0x2E
        // /^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$/
        var re = v.filter { $0 == at }.count == 1 && !v.contains(where: space.contains)
        if re {
            let i = v.firstIndex(of: at)!
            let labels = v[(i + 1)...].split(separator: dot, omittingEmptySubsequences: false)
            re = i > 0 && labels.count >= 2 && labels.allSatisfy { !$0.isEmpty }
        }
        let dotDot = zip(v, v.dropFirst()).contains { $0 == dot && $1 == dot }
        let local = v.prefix { $0 != at }
        let ok = v.count <= 254 && re && !dotDot && local.count <= 64
        return ok ? nil : badEmail
    }

    /// The e164 number, or the line shown.
    static func phone(_ raw: String, _ cc: String) -> Result<String, MessageCheck.LineError> {
        let r = trim(raw)
        if r.isEmpty { return .success("") }
        let allowed = Set("0123456789().-".utf16).union(space)
        if r.contains(where: { !allowed.contains($0) }) {
            return .failure(.init("Use digits only. The country code +\(cc) is already added."))
        }
        var d = String(decoding: r.filter { (0x30...0x39).contains($0) }, as: UTF16.self)
        if cc == "1" {
            if d.count == 11 && d.first == "1" { d.removeFirst() }
            if d.count != 10 { return .failure(.init("A +1 number has ten digits: the area code and the number.")) }
        } else if d.count < 4 || d.count > 14 || (cc + d).count > 15 {
            return .failure(.init("This number is too \(d.count < 4 ? "short" : "long") for +\(cc)."))
        }
        return .success("+" + cc + d)
    }
}

final class DeepMessageCheckTests: XCTestCase {
    /// Characters a person can type or paste into the email field. Newlines are left out (the browser strips them
    /// from an email field), and so are U+FEFF and U+0085, which nobody types, and U+200B, which Foundation's trim
    /// removes and JavaScript's does not (a lone one gets "Enter an email address" in place of "This does not look like
    /// an email address": both refuse it).
    static let asciiParts = ["a", "b", "z", "Q", "0", "9", ".", ".", "@", "@", "-", "_", "+", "'", "%", "!", " ", "\t", ",", ";",
                             "example", "com", "name", "co.uk", "..", ".@", "@."]
    static let unicodeParts = asciiParts + ["\u{E9}", "e\u{301}", "\u{301}", "\u{1F600}", "\u{1F469}\u{200D}\u{1F4BB}", "\u{4E2D}",
                                            "\u{5D0}", "\u{A0}", "\u{2003}", "\u{3000}", "\u{1D54F}", "\u{308}"]

    func emailInputs(_ parts: [String], seed: UInt64, count: Int) -> [String] {
        var r = DeepRNG(seed)
        var out: [String] = []
        for _ in 0..<count {
            switch r.int(0...3) {
            case 0: out.append(r.string(parts, 0...12))
            case 1: out.append(r.string(parts, 1...6) + "@" + r.string(parts, 1...6) + "." + r.string(parts, 1...4))
            case 2: // near the length limits
                out.append(r.string(parts, 20...70) + "@" + r.string(parts, 1...3) + ".com")
            default:
                out.append("a@" + (0..<r.int(1...40)).map { _ in r.string(parts, 1...8) }.joined(separator: ".") + ".io")
            }
        }
        return out
    }

    func compareEmails(_ inputs: [String]) -> String? {
        let fails = { (s: String) in MessageCheck.email(s) != DeepWebsiteForm.email(s) }
        guard let first = inputs.filter(fails).min(by: { $0.utf16.count < $1.utf16.count }) else { return nil }
        let small = deepShrink(first, fails)
        return "\(deepShow(small)): app says \(MessageCheck.email(small) ?? "ok"), website says \(DeepWebsiteForm.email(small) ?? "ok")"
    }

    /// The app's check is the website's word for word: on plain typed addresses every answer is the same.
    func testEmailMatchesTheWebsiteScriptOnPlainText() {
        let inputs = emailInputs(Self.asciiParts, seed: 1, count: 20_000)
        let m = compareEmails(inputs)
        if let m { print("DEEP email differs from the website: " + m) }
        XCTAssertNil(m)
    }

    /// The same with accents, emoji, other scripts and wide spaces: the website counts the length limits (64 before
    /// the @, 254 in all) in UTF-16 units and sees an "@" or "." even when a combining mark follows it.
    func testEmailMatchesTheWebsiteScriptOnUnicodeText() {
        let inputs = emailInputs(Self.unicodeParts, seed: 2, count: 20_000)
            + [String(repeating: "\u{1F600}", count: 40) + "@example.com", "name@example.\u{301}com", "a@\u{308}b.co"]
        let m = compareEmails(inputs)
        if let m { print("DEEP email differs from the website: " + m) }
        XCTAssertNil(m)
    }

    /// Addresses a contact form meets, and what the website's form says to each.
    func testEmailTable() {
        let a64 = String(repeating: "a", count: 64)
        let long254 = a64 + "@" + String(repeating: "b", count: 63) + "." + String(repeating: "c", count: 63) + "." + String(repeating: "d", count: 61)
        XCTAssertEqual(long254.count, 254)
        let ok = ["name@example.com", "first.last@example.com", "first_last+news@mail.example.co.uk", "x@y.io", "UPPER@EXAMPLE.COM",
                  "o'neil@example.ie", "1234567890@example.com", "a@b-c.com", "user%tag@example.org", "\t name@example.com \t",
                  "\u{A0}name@example.com\u{3000}", a64 + "@example.com", long254, "name@xn--bcher-kva.example",
                  "\u{540D}\u{524D}@\u{4F8B}\u{3048}.jp", "a.b.c.d@e.f.g.h", "_@_._", "-@-.-"]
        let bad = ["", "   ", "\u{3000}", "name", "name@", "@example.com", "name@example", "name@example.", "name@.example.com",
                   "name@example..com", "na..me@example.com", "name@@example.com", "na me@example.com", "name@exa mple.com",
                   "name@example.com.", "a" + a64 + "@example.com", long254 + "d", "name@example,com", "name\u{2003}@example.com",
                   "name@example.com\u{A0}x", "name@ex\tample.com", "a@b@c.com", "@", ".@.", "name.@.example.com"]
        for s in ok {
            XCTAssertNil(MessageCheck.email(s), deepShow(s))
            XCTAssertNil(DeepWebsiteForm.email(s), "website: " + deepShow(s))
        }
        for s in bad {
            XCTAssertNotNil(MessageCheck.email(s), deepShow(s))
            XCTAssertNotNil(DeepWebsiteForm.email(s), "website: " + deepShow(s))
            XCTAssertEqual(MessageCheck.email(s), DeepWebsiteForm.email(s), deepShow(s))
        }
    }

    /// The phone check gives the website's number or the website's line, for generated input and calling codes.
    func testPhoneMatchesTheWebsiteScript() {
        var r = DeepRNG(3)
        let parts = ["0", "1", "2", "5", "7", "9", "555", "123", "4567", " ", "  ", "(", ")", ".", "-", "+", "\t", "\u{A0}", "x",
                     "\u{663}", "\u{FF15}", "#", "/", "e", "\u{2003}", "1 "]
        let codes = ["1", "44", "49", "353", "7", "880", "998", "86", "61", "1", "1"]
        var smallest: (String, String)?
        for _ in 0..<30_000 {
            let raw = r.string(parts, 0...16), cc = r.pick(codes)
            let fails = { (s: String) -> Bool in
                let app = MessageCheck.phone(s, callingCode: cc).map(\.e164)
                return app != DeepWebsiteForm.phone(s, cc)
            }
            if fails(raw) {
                let s = deepShrink(raw, fails)
                if smallest == nil || s.count < smallest!.0.count { smallest = (s, cc) }
            }
        }
        if let (s, cc) = smallest {
            print("DEEP phone \(deepShow(s)) with +\(cc): app \(MessageCheck.phone(s, callingCode: cc)), website \(DeepWebsiteForm.phone(s, cc))")
        }
        XCTAssertNil(smallest.map { $0.0 })
    }

    /// The shapes the form promises: a +1 number shows as (555) 123-4567 and is "+1" and ten digits; any other number
    /// is "+", the code and four to fourteen digits, fifteen at most with the code (E.164).
    func testPhoneShapes() {
        let table: [(String, String, String?)] = [
            ("(555) 123-4567", "1", "+15551234567"), ("555.123.4567", "1", "+15551234567"), ("1-555-123-4567", "1", "+15551234567"),
            ("15551234567", "1", "+15551234567"), ("25551234567", "1", nil), ("555 123 456", "1", nil), ("+1 555 123 4567", "1", nil),
            ("1 1 555 123 4567", "1", nil), ("020 7946 0958", "44", "+4402079460958"), ("1234", "44", "+441234"), ("123", "44", nil),
            ("12345678901234", "7", "+712345678901234"), ("12345678901234", "44", nil), ("123456789012345", "7", nil),
            ("12345678901", "880", "+88012345678901"), ("123456789012", "880", "+880123456789012"), ("1234567890123", "880", nil), ("  ", "44", ""), ("()-. ", "44", nil),
        ]
        for (raw, cc, want) in table {
            switch MessageCheck.phone(raw, callingCode: cc) {
            case .success(let p): XCTAssertEqual(p.e164, want, "\(raw) +\(cc)")
            case .failure(let e): XCTAssertNil(want, "\(raw) +\(cc): \(e.line)")
            }
        }
        var r = DeepRNG(5)
        for _ in 0..<5000 {
            let raw = r.string(["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", " ", "-", "(", ")", "."], 0...20)
            let cc = r.pick(["1", "44", "353", "7", "998"])
            guard case .success(let p) = MessageCheck.phone(raw, callingCode: cc), !p.e164.isEmpty else { continue }
            let digits = p.e164.dropFirst()
            XCTAssertTrue(p.e164.hasPrefix("+" + cc) && digits.allSatisfy(\.isNumber) && digits.count <= 15, p.e164)
            if cc == "1" {
                XCTAssertEqual(p.e164.count, 12, p.e164)
                let d = Array(p.e164.dropFirst(2))
                XCTAssertEqual(p.shown, "(\(String(d[0..<3]))) \(String(d[3..<6]))-\(String(d[6...]))")
            } else {
                XCTAssertTrue((4...14).contains(digits.count - cc.count), p.e164)
            }
        }
    }

    func testMessageNeedsVisibleText() {
        for s in ["", " ", "\n", "\r\n", "\t \t", "\u{A0}", "\u{3000}", "\u{2028}", " \n \u{2003} "] {
            XCTAssertEqual(MessageCheck.message(s), "Write a message first.", deepShow(s))
        }
        for s in ["Hi", " x ", "\u{1F600}", "\n\n.\n", "e\u{301}", "\u{5D0}"] {
            XCTAssertNil(MessageCheck.message(s), deepShow(s))
        }
    }
}

// MARK: - Words

final class DeepWordsTests: XCTestCase {
    /// Megabytes as the phone shows them: one decimal under ten ("8.1 MB"), whole from ten up ("24 MB"), always with a
    /// no-break space, never going down as the size goes up, and within rounding of the true size.
    func testMegabytesFormat() {
        var r = DeepRNG(9)
        var sizes: [Int] = [0, 1, 49_999, 50_000, 999_999, 1_000_000, 9_949_999, 9_950_000, 9_950_001, 9_999_999, 10_000_000,
                            10_499_999, 10_500_000, 99_999_999, 1_000_000_000]
        for _ in 0..<20_000 { sizes.append(r.int(0...200_000_000)) }
        sizes.sort()
        var last = -1.0
        var smallestBad: Int?
        for b in sizes {
            let s = Words.megabytes(b)
            XCTAssertTrue(s.hasSuffix("\u{A0}MB") && !s.contains(" "), s)
            let num = String(s.dropLast(3))
            guard let v = Double(num) else { XCTFail("not a number: \(s)"); continue }
            let mb = Double(b) / 1_000_000
            XCTAssertGreaterThanOrEqual(v, last, "\(b) bytes shows less than a smaller size")
            last = v
            XCTAssertLessThanOrEqual(abs(v - mb), num.contains(".") ? 0.05 + 1e-9 : 0.5 + 1e-9, "\(b) bytes as \(s)")
            if num.contains(".") != (v < 10) || (num.contains(".") && num.split(separator: ".")[1].count != 1) {
                if smallestBad == nil { smallestBad = b }
            }
        }
        if let b = smallestBad { print("DEEP megabytes(\(b)) = \(deepShow(Words.megabytes(b))): a decimal shown for ten or more") }
        XCTAssertNil(smallestBad)
        _ = Words.megabytes(Int.max)
    }

    /// Every word the app shows is filled in, trimmed, free of doubled spaces and free of digits (counts go stale,
    /// so nothing here is a count), and the three tab names differ.
    func testWordsAreCleanAndCarryNoCounts() {
        let all = [Words.appName, Words.Tab.home, Words.Tab.latest, Words.Tab.gallery, Words.Tab.experiments, Words.read,
                   Words.openGallery, Words.alsoInProject, Words.continueReading, Words.new, Words.updated, Words.share,
                   Words.copyLink, Words.linkCopied, Words.back, Words.close, Words.contents, Words.textSize, Words.search,
                   Words.settings, Words.galleryName, Words.todaysPicture, Words.todaysPictureDescription, Words.fromTheEssay,
                   Words.fiveExperiments, Words.experiment, Words.offlineLine, Words.needsConnection, Words.didNotLoad,
                   Words.tryAgain, Words.firstVisitNeedsConnection, Words.essayWithdrawn, Words.pageWithdrawn, Words.keepForOffline,
                   Words.shareArticle, Words.sharePage, Words.keepGallery, Words.keep, Words.stop, Words.remove, Words.deviceFull, Words.savedToPhotos,
                   Words.alreadySaved, Words.saveAgain, Words.photosNotAllowed, Words.notSaved, Words.cancel, Words.ok,
                   Words.openInSafari, Words.sendMessage, Words.privacyPolicy, Words.about, MessageCheck.couldNotSend, MessageCheck.thanks]
        for w in all {
            XCTAssertFalse(w.isEmpty)
            XCTAssertEqual(w, w.trimmingCharacters(in: .whitespacesAndNewlines), deepShow(w))
            XCTAssertFalse(w.contains("  "), deepShow(w))
            XCTAssertFalse(w.contains { $0.isASCII && $0.isNumber }, "a digit in \(deepShow(w))")
        }
        let tabs = [Words.Tab.home, Words.Tab.latest, Words.Tab.gallery, Words.Tab.experiments]
        XCTAssertEqual(Set(tabs).count, tabs.count)
        for x in ["3", "17", "\u{1F600}", "8.1\u{A0}MB", ""] {
            XCTAssertEqual(Words.keeping(x, of: "99"), "Keeping, \(x) of 99")
            XCTAssertTrue(Words.kept(x).hasSuffix(x))
            XCTAssertTrue(Words.keptByItself(x).contains(x + "."))
        }
    }
}
