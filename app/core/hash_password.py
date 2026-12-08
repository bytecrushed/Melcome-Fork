


from passlib.context import CryptContext
import getpass

def hash_password():
    pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
    
    # Get password securely
    password = getpass.getpass("Enter password to hash: ")
    confirm_password = getpass.getpass("Confirm password: ")
    
    if password != confirm_password:
        print("Passwords don't match!")
        return
    
    hashed = pwd_context.hash(password)
    print(f"\nHashed password: {hashed}")
    print("\nUse this hash in your SQL insert statement.")

if __name__ == "__main__":
    hash_password()