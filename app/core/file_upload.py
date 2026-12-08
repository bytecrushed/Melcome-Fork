import os
import shutil
from uuid import uuid4
from fastapi import UploadFile, HTTPException, status
from typing import Optional
import magic  # python-magic-bin for Windows or python-magic for Linux
from fastapi.responses import FileResponse
from .encryption import encryption_service

# Configuration
UPLOAD_DIR = os.getenv('UPLOAD_DIR', 'secure_uploads')
ENCRYPTED_UPLOAD_DIR = os.getenv('ENCRYPTED_UPLOAD_DIR', 'encrypted_uploads')
MAX_FILE_SIZE = int(os.getenv('MAX_FILE_SIZE', 10485760))  # 10MB
ALLOWED_FILE_TYPES = os.getenv('ALLOWED_FILE_TYPES', '.pdf,.jpg,.jpeg,.png,.doc,.docx, .zip').split(',')

# Create secure directories
os.makedirs(UPLOAD_DIR, exist_ok=True)
os.makedirs(ENCRYPTED_UPLOAD_DIR, exist_ok=True)

class SecureFileUpload:
    def __init__(self):
        self.mime = magic.Magic(mime=True)
    
    async def validate_file(self, file: UploadFile) -> bool:
        """Validate file type and size for GDPR compliance"""
        if not file:
            return False
        
        # Check file size
        file.file.seek(0, 2)  # Seek to end
        file_size = file.file.tell()
        file.file.seek(0)  # Reset to beginning
        
        if file_size > MAX_FILE_SIZE:
            raise HTTPException(
                status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
                detail=f"File too large. Maximum size is {MAX_FILE_SIZE} bytes"
            )
        
        # Check file type using magic numbers (more reliable than extension)
        file_content = await file.read(2048)  # Read first 2KB for magic number detection
        await file.seek(0)  # Reset to beginning
        
        mime_type = self.mime.from_buffer(file_content)
        allowed_mime_types = [
            'application/pdf',
            'image/jpeg', 
            'image/png',
            'application/msword',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            'application/zip',  # Standard ZIP files
            'application/x-zip-compressed'  # Alternative MIME type for ZIP
        ]
        
        if mime_type not in allowed_mime_types:
            raise HTTPException(
                status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
                detail=f"File type not allowed. Allowed types: {', '.join(ALLOWED_FILE_TYPES)}"
            )
        
        return True
    
    async def save_encrypted_file(self, upload_file: UploadFile, file_type: str) -> str:
        """Save and encrypt an uploaded file with validation"""
        try:
            # Validate file first
            await self.validate_file(upload_file)
            
            # Create temporary file
            temp_filename = f"temp_{uuid4()}{upload_file.filename}"
            temp_path = os.path.join(UPLOAD_DIR, temp_filename)
            
            with open(temp_path, "wb") as buffer:
                shutil.copyfileobj(upload_file.file, buffer)
            
            # Encrypt and store permanently
            encrypted_filename = f"{uuid4()}.enc"
            encrypted_path = os.path.join(ENCRYPTED_UPLOAD_DIR, encrypted_filename)
            
            success = encryption_service.encrypt_file(temp_path, encrypted_path)
            
            # Clean up temporary file
            os.remove(temp_path)
            
            if not success:
                raise HTTPException(
                    status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                    detail="File encryption failed"
                )
            
            return encrypted_path
            
        except HTTPException:
            raise
        except Exception as e:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail=f"File upload failed: {str(e)}"
            )

# Singleton instance
file_uploader = SecureFileUpload()






