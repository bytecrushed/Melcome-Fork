import os
import logging
from cryptography.fernet import Fernet
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
import base64
from typing import Optional

logger = logging.getLogger(__name__)

class EncryptionService:
    def __init__(self):
        # Get encryption key from environment variables
        encryption_password = os.getenv('ENCRYPTION_PASSWORD')
        encryption_salt = os.getenv('ENCRYPTION_SALT')
        
        if not encryption_password or not encryption_salt:
            logger.error("Encryption environment variables not set")
            raise ValueError("Encryption configuration missing")
        
        self.key = self._derive_key(encryption_password, encryption_salt.encode())
        self.cipher = Fernet(self.key)
        logger.info("Encryption service initialized successfully")
    
    def _derive_key(self, password: str, salt: bytes) -> bytes:
        """Derive a cryptographic key from a password using PBKDF2"""
        kdf = PBKDF2HMAC(
            algorithm=hashes.SHA256(),
            length=32,
            salt=salt,
            iterations=100000,  # NIST recommended minimum
        )
        return base64.urlsafe_b64encode(kdf.derive(password.encode()))
    
    def encrypt_string(self, plaintext: str) -> Optional[str]:
        """Encrypt a string and return base64 encoded ciphertext"""
        if not plaintext:
            return None
        try:
            encrypted = self.cipher.encrypt(plaintext.encode())
            return base64.urlsafe_b64encode(encrypted).decode()
        except Exception as e:
            logger.error(f"String encryption failed: {e}")
            return None
    
    def decrypt_string(self, ciphertext: str) -> Optional[str]:
        """Decrypt a base64 encoded ciphertext"""
        if not ciphertext:
            return None
        try:
            decoded = base64.urlsafe_b64decode(ciphertext.encode())
            decrypted = self.cipher.decrypt(decoded)
            return decrypted.decode()
        except Exception as e:
            logger.error(f"String decryption failed: {e}")
            return None
    
    def encrypt_file(self, input_path: str, output_path: str) -> bool:
        """Encrypt a file and save to output path"""
        try:
            with open(input_path, 'rb') as f:
                data = f.read()
            
            encrypted_data = self.cipher.encrypt(data)
            
            with open(output_path, 'wb') as f:
                f.write(encrypted_data)
            
            logger.info(f"File encrypted successfully: {input_path} -> {output_path}")
            return True
        except Exception as e:
            logger.error(f"File encryption failed: {e}")
            return False
    
    def decrypt_file(self, input_path: str, output_path: str) -> bool:
        """Decrypt a file and save to output path"""
        try:
            with open(input_path, 'rb') as f:
                encrypted_data = f.read()
            
            decrypted_data = self.cipher.decrypt(encrypted_data)
            
            with open(output_path, 'wb') as f:
                f.write(decrypted_data)
            
            logger.info(f"File decrypted successfully: {input_path} -> {output_path}")
            return True
        except Exception as e:
            logger.error(f"File decryption failed: {e}")
            return False
    
    def health_check(self) -> bool:
        """Verify encryption service is working correctly"""
        try:
            test_data = "GDPR_COMPLIANCE_TEST_2024"
            encrypted = self.encrypt_string(test_data)
            decrypted = self.decrypt_string(encrypted)
            return decrypted == test_data
        except Exception as e:
            logger.error(f"Encryption health check failed: {e}")
            return False

# Singleton instance
encryption_service = EncryptionService()