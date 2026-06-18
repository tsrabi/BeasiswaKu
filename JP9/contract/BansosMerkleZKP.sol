// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./IdentityMerkleVerifier.sol";

/**
 * @title BansosMerkleZKP
 * @dev Modifikasi arsitektur ZMC-Framework Jurnal untuk Distribusi Beasiswa Mahasiswa
 */
contract BansosMerkleZKP {
    Groth16Verifier private verifier;
    
    // Root dari Merkle Tree database mahasiswa penerima beasiswa
    bytes32 public currentMerkleRoot; 
    address public admin;             // Otoritas (Departemen Akademik)

    // Parameter Aturan Beasiswa
    uint256 public nominalBansos = 7500000; // Rp 7.500.000 per klaim
    
    // Mapping dengan key 'bytes32' hasil hash anonim untuk kepatuhan UU PDP (Privasi)
    mapping(bytes32 => uint256) public lastClaimedPeriod; // Melacak periode terakhir klaim (Format: YYYYMM)
    mapping(bytes32 => bool) public blacklistedHash;     // Memblokir hash jika terindikasi fraud

    // Events untuk transparansi publik dan pelacakan off-chain
    event BansosDisbursed(bytes32 indexed userHash, uint256 amount, uint256 period, uint256 timestamp);
    event MerkleRootUpdated(bytes32 indexed oldRoot, bytes32 indexed newRoot);
    event HashBlacklisted(bytes32 indexed userHash, bool status);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Akses ditolak: Hanya untuk Admin Dinas Sosial");
        _;
    }

    constructor(address _verifierAddress) {
        admin = msg.sender;
        verifier = Groth16Verifier(_verifierAddress);
    }

    /**
     * @notice Memperbarui Merkle Root database mahasiswa secara berkala (Batch pembaruan data mahasiswa penerima)
     * @param _newRoot Nilai root baru yang merangkum ribuan data mahasiswa penerima beasiswa terbaru
     */
    function updateDTKSRoot(bytes32 _newRoot) external onlyAdmin {
        emit MerkleRootUpdated(currentMerkleRoot, _newRoot);
        currentMerkleRoot = _newRoot;
    }

    /**
     * @notice Mengubah status pemblokiran hash identitas tertentu jika terjadi kecurangan
     */
    function setBlacklistStatus(bytes32 _userHash, bool _status) external onlyAdmin {
        blacklistedHash[_userHash] = _status;
        emit HashBlacklisted(_userHash, _status);
    }

    /**
     * @notice Fungsi bagi mahasiswa untuk mengajukan beasiswa secara mandiri dan anonim
     * @param _userHash Hash identitas anonim mahasiswa yang mengajukan
     * @param _currentPeriod Kode semester pengajuan berjalan (Contoh: 202701 untuk Semester 1 2027)
     * @param a Komponen Proof ZKP parameter A
     * @param b Komponen Proof ZKP parameter B
     * @param c Komponen Proof ZKP parameter C
     * @param input Input publik sirkuit (Indeks ke-0 harus diisi kecocokan dengan Merkle Root)
     */
    function claimBansos(
        bytes32 _userHash,
        uint256 _currentPeriod,
        uint256[2] calldata a,
        uint256[2][2] calldata b,
        uint256[2] calldata c,
        uint256[2] calldata input
    ) external {
        // 1. Cek Aturan Bisnis Beasiswa
        require(!blacklistedHash[_userHash], "Error: Identitas ini sedang ditangguhkan/diblokir");
        require(lastClaimedPeriod[_userHash] < _currentPeriod, "Error: Anda sudah mengajukan beasiswa pada semester ini");

        // 2. Verifikasi Kriptografi ZKP (Logika Inti Jurnal)
        // Memvalidasi bahwa mahasiswa termasuk penerima beasiswa tanpa admin tahu data asli di balik _userHash tersebut
        bool proofValid = verifier.verifyProof(a, b, c, input);
        require(proofValid, "Error: Bukti ZKP tidak sah. Anda tidak terdaftar di DTKS");

        // 3. Eksekusi Pencatatan
        lastClaimedPeriod[_userHash] = _currentPeriod;
        
        // Catatan: Jika ingin mengirimkan dana crypto asli (misal rupiah digital/stablecoin), 
        // logika "payable(msg.sender).transfer(nominalBansos);" bisa diaktifkan di sini.

        emit BansosDisbursed(_userHash, nominalBansos, _currentPeriod, block.timestamp);
    }
}