from fastapi import FastAPI, Depends, HTTPException
from sqlalchemy.orm import Session
from database import SessionLocal, engine
import models, schemas
from typing import List
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from jose import JWTError, jwt
from fastapi import Security
from datetime import datetime, timedelta
import hashlib
from fastapi.middleware.cors import CORSMiddleware
from fastapi import FastAPI, Depends, HTTPException, UploadFile, File
import os
from fastapi import status

app = FastAPI()

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Change this to your frontend URL in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

models.Base.metadata.create_all(bind=engine)

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

# Secret key for JWT
SECRET_KEY = "your-secret-key"
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 30

def hash_password(password: str) -> str:
    # Simple hash (for demo only, use bcrypt/passlib in production)
    return hashlib.sha256(password.encode()).hexdigest()

def verify_password(plain_password: str, hashed_password: str) -> bool:
    return hash_password(plain_password) == hashed_password

def create_access_token(data: dict, expires_delta: timedelta = None):
    to_encode = data.copy()
    expire = datetime.utcnow() + (expires_delta or timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES))
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt

# -----------------------
# Authentication
# -----------------------

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="token")

@app.post("/register", response_model=schemas.UserOut ,tags=["Authentication"])
def register(user: schemas.UserCreate, db: Session = Depends(get_db)):
    username = user.username
    if db.query(models.User).filter(models.User.username == username).first():
        raise HTTPException(status_code=400, detail="Username already registered")
    if db.query(models.User).filter(models.User.email == user.email).first():
        raise HTTPException(status_code=400, detail="Email already registered")
    db_user = models.User(
        username=username,
        email=user.email,
        hashed_password=hash_password(user.password),
        name=user.name,
        phone=user.phone,  # เพิ่มบรรทัดนี้
        birthdate=user.birthdate,
        status=user.status,
        type_id=user.type_id
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user
@app.get("/users/me", response_model=schemas.UserOut, tags=["Authentication"])
def read_users_me(token: str = Depends(oauth2_scheme), db: Session = Depends(get_db)):
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        username = payload.get("sub")
        if username is None:
            raise HTTPException(status_code=401, detail="Invalid token")
        user = db.query(models.User).filter(models.User.username == username).first()
        if user is None:
            raise HTTPException(status_code=404, detail="User not found")
        return user
    except JWTError:
        raise HTTPException(status_code=401, detail="Invalid token")

@app.post("/token", response_model=schemas.Token   , tags=["Authentication"])
def login(form_data: OAuth2PasswordRequestForm = Depends(), db: Session = Depends(get_db)):
    user = db.query(models.User).filter(models.User.username == form_data.username).first()
    if not user or not verify_password(form_data.password, user.hashed_password):
        raise HTTPException(status_code=401, detail="Incorrect username or password")

    access_token = create_access_token(data={"sub": user.username})
    return {"access_token": access_token, "token_type": "bearer"}

# Auth protected route
def get_current_user(token: str = Depends(oauth2_scheme), db: Session = Depends(get_db)):
    try:
        payload = jwt.decode(token, "your-secret-key", algorithms=["HS256"])
        username = payload.get("sub")
        if username is None:
            raise HTTPException(status_code=401, detail="Invalid token")
        user = db.query(models.User).filter(models.User.username == username).first()
        return user
    except JWTError:
        raise HTTPException(status_code=401, detail="Invalid token")

@app.get("/me", response_model=schemas.UserOut, tags=["Authentication"])
def read_users_me(current_user: models.User = Depends(get_current_user)):
    return current_user
# -----------------------
# Users
# -----------------------

@app.post("/users/", tags=["Users"])
def create_user(user: schemas.UserCreate, db: Session = Depends(get_db)):
    db_user = models.User(
        name=user.name,
        username=user.username,
        hashed_password=hash_password(user.password),
        email=user.email,
        phone=user.phone,  # เพิ่มบรรทัดนี้
        birthdate=user.birthdate,
        status=user.status,
        image=user.image,
        type_id=user.type_id
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user
@app.patch("/users/{user_id}", tags=["Users"])
def update_user(user_id: int, user_update: schemas.UserUpdate, db: Session = Depends(get_db)):
    db_user = db.query(models.User).filter(models.User.id == user_id).first()

    if not db_user:
        raise HTTPException(status_code=404, detail="User not found")

    update_data = user_update.dict(exclude_unset=True)
    # Handle password update securely
    if "password" in update_data and update_data["password"] is not None:
        db_user.hashed_password = hash_password(update_data.pop("password"))
    elif "password" in update_data:
        update_data.pop("password")
    update_data.pop("dedcution_id", None)
    for key, value in update_data.items():
        if value is not None:
            setattr(db_user, key, value)

    db.commit()
    db.refresh(db_user)
    return db_user

@app.get("/users/", response_model=List[schemas.UserOut], tags=["Users"])
def read_users(skip: int = 0, limit: int = 10, db: Session = Depends(get_db)):
    users = db.query(models.User).offset(skip).limit(limit).all()
    return users

@app.get("/users/{user_id}", response_model=schemas.UserOut, tags=["Users"])
def read_user(user_id: int, db: Session = Depends(get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user


@app.delete("/users/{user_id}", tags=["Users"])
def delete_user(user_id: int, db: Session = Depends(get_db)):
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    db.delete(user)
    db.commit()
    return {"detail": "User deleted successfully"}

UPLOAD_DIR = os.path.join(os.path.dirname(__file__), "uploads")
os.makedirs(UPLOAD_DIR, exist_ok=True)

@app.post("/users/{user_id}/upload-image", tags=["Users"])
def upload_user_image(user_id: int, image: UploadFile = File(...), db: Session = Depends(get_db)):
    db_user = db.query(models.User).filter(models.User.id == user_id).first()
    if not db_user:
        raise HTTPException(status_code=404, detail="User not found")
    # Save file
    file_ext = os.path.splitext(image.filename)[1]
    filename = f"user_{user_id}{file_ext}"
    file_path = os.path.join(UPLOAD_DIR, filename)
    with open(file_path, "wb") as buffer:
        buffer.write(image.file.read())
    # Update user image path (save only filename)
    db_user.image = filename
    db.commit()
    db.refresh(db_user)
    return {"filename": filename, "image_path": db_user.image}

@app.get("/users/{user_id}/image", tags=["Users"])
def get_user_image(user_id: int, db: Session = Depends(get_db)):        
    db_user = db.query(models.User).filter(models.User.id == user_id).first()
    if not db_user or not db_user.image:
        raise HTTPException(status_code=404, detail="User or image not found")
    # รองรับทั้งกรณี image มี uploads/ หรือไม่มี
    image_filename = db_user.image
    if image_filename.startswith("uploads/"):
        image_filename = image_filename.replace("uploads/", "")
    image_path = os.path.join(UPLOAD_DIR, image_filename)
    if not os.path.exists(image_path):
        raise HTTPException(status_code=404, detail="Image file not found")
    return {"image_path": db_user.image}
# -----------------------
# Files
# -----------------------

@app.post("/files/", tags=["Files"])
def upload_file(
    file: schemas.FileCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    data = file.dict(exclude_unset=True)
    data["user_id"] = current_user.id
    db_file = models.File(**data)
    db.add(db_file)
    db.commit()
    db.refresh(db_file)
    return db_file

@app.get("/files/", response_model=List[schemas.File], tags=["Files"])
def read_files(skip: int = 0, limit: int = 10, db: Session = Depends(get_db)):
    files = db.query(models.File).offset(skip).limit(limit).all()
    return files

@app.get("/files/{file_id}", response_model=schemas.File, tags=["Files"])
def read_file(file_id: int, db: Session = Depends(get_db)):
    file = db.query(models.File).filter(models.File.id == file_id).first()
    if not file:
        raise HTTPException(status_code=404, detail="File not found")
    return file

@app.patch("/files/{file_id}", tags=["Files"])
def update_file(file_id: int, file_update: schemas.FileUpdate, db: Session = Depends(get_db)):
    db_file = db.query(models.File).filter(models.File.id == file_id).first()
    if not db_file:
        raise HTTPException(status_code=404, detail="File not found")  
    update_data = file_update.dict(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_file, key, value)
    db.commit()
    db.refresh(db_file)
    return db_file


@app.delete("/files/{file_id}", tags=["Files"])
def delete_file(file_id: int, db: Session = Depends(get_db)):
    file = db.query(models.File).filter(models.File.id == file_id).first()
    if not file:
        raise HTTPException(status_code=404, detail="File not found")
    db.delete(file)
    db.commit()
    return {"detail": "File deleted successfully"}

@app.post("/files/upload", response_model=schemas.FileUploadResponse, tags=["Files"])
def upload_file_to_server(
    uploaded_file: UploadFile = File(...),
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    if not current_user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Not authenticated")
    file_ext = os.path.splitext(uploaded_file.filename)[1]
    filename = f"user_{current_user.id}_{int(datetime.utcnow().timestamp())}{file_ext}"
    file_path = os.path.join(UPLOAD_DIR, filename)
    with open(file_path, "wb") as buffer:
        buffer.write(uploaded_file.file.read())
    db_file = models.File(file=filename, user_id=current_user.id)
    db.add(db_file)
    db.commit()
    db.refresh(db_file)
    return schemas.FileUploadResponse(id=db_file.id, filename=filename, file_path=db_file.file)

# -----------------------
# Incomes
# -----------------------

@app.post("/incomes/", tags=["Incomes"])
def create_income(
    income: schemas.IncomeCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    data = income.dict(exclude_unset=True)
    data["user_id"] = current_user.id
    db_income = models.Income(**data)
    db.add(db_income)
    db.commit()
    db.refresh(db_income)
    return db_income

@app.get("/incomes/", response_model=List[schemas.Income], tags=["Incomes"])
def read_incomes(skip: int = 0, limit: int = 10, db: Session = Depends(get_db)):
    incomes = db.query(models.Income).offset(skip).limit(limit).all()
    return incomes

@app.get("/incomes/{income_id}", response_model=schemas.Income, tags=["Incomes"])
def read_income(income_id: int, db: Session = Depends(get_db)):
    income = db.query(models.Income).filter(models.Income.id == income_id).first()
    if not income:
        raise HTTPException(status_code=404, detail="Income not found")
    return income

@app.patch("/incomes/{income_id}", tags=["Incomes"])
def update_income(income_id: int, income_update: schemas.IncomeUpdate, db: Session = Depends(get_db)):
    db_income = db.query(models.Income).filter(models.Income.id == income_id).first()
    if not db_income:
        raise HTTPException(status_code=404, detail="Income not found")
    update_data = income_update.dict(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_income, key, value)  
    db.commit()
    db.refresh(db_income)
    return db_income

@app.delete("/incomes/{income_id}", tags=["Incomes"])
def delete_income(income_id: int, db: Session = Depends(get_db)):
    income = db.query(models.Income).filter(models.Income.id == income_id).first()
    if not income:
        raise HTTPException(status_code=404, detail="Income not found")
    db.delete(income)
    db.commit()
    return {"detail": "Income deleted successfully"}

def calculate_tax(income: float) -> float:
    # ตัวอย่างสูตรคำนวณภาษี (เช่น progressive)
    if income <= 150000:
        return 0
    elif income <= 300000:
        return (income - 150000) * 0.05
    elif income <= 500000:
        return (150000 * 0.05) + (income - 300000) * 0.1
    # ... เพิ่มช่วงอื่นๆ ตามต้องการ ...
    else:
        return (150000 * 0.05) + (200000 * 0.1) + (income - 500000) * 0.2

def calculate_tax_with_type(total_income: float, type_id: int, deduction_percent: float = None) -> float:
    """
    - type_id 1: หักเหมา 50% (fix)
    - type_id 2: หักเหมาได้ 50% หรือ 60% (ต้องส่ง deduction_percent มาด้วย)
    """
    if type_id == 1:
        deduction = total_income * 0.5
    elif type_id == 2:
        if deduction_percent == 60:
            deduction = total_income * 0.6
        else:
            deduction = total_income * 0.5
    else:
        deduction = 0

    # taxable_income คือ รายได้สุทธิหลังหักเหมา
    taxable_income = max(total_income - deduction, 0)
    return taxable_income  # return เฉพาะเงินได้สุทธิ

# ตัวอย่าง:
# ถ้า total_income = 600000, หักเหมา 50% (type_id=1 หรือ type_id=2, deduction_percent=50)
# deduction = 600000 * 0.5 = 300000
# taxable_income = 600000 - 300000 = 300000

@app.get("/incomes/{income_id}/tax", tags=["Incomes"])
def get_income_tax(
    income_id: int,
    db: Session = Depends(get_db),
    deduction_percent: float = None  # ส่ง 60 หรือ 50 ได้ถ้า type_id == 2
):
    income = db.query(models.Income).filter(models.Income.id == income_id).first()
    if not income:
        raise HTTPException(status_code=404, detail="Income not found")
    user = db.query(models.User).filter(models.User.id == income.user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    total_income = income.salary + income.otherIncome
    taxable_income = calculate_tax_with_type(total_income, user.type_id, deduction_percent)
    return {
        "income_id": income_id,
        "user_id": user.id,
        "type_id": user.type_id,
        "total_income": total_income,
        "taxable_income": taxable_income
    }
# -----------------------
# Types
# -----------------------

@app.post("/types/", tags=["Types"])
def create_type(type: schemas.TypeCreate, db: Session = Depends(get_db)):
    db_type = models.Type(**type.dict())
    db.add(db_type)
    db.commit()
    db.refresh(db_type)
    return db_type

@app.get("/types/", response_model=List[schemas.Type], tags=["Types"])
def read_types(skip: int = 0, limit: int = 10, db: Session = Depends(get_db)):
    types = db.query(models.Type).offset(skip).limit(limit).all()
    return types

@app.get("/types/{type_id}", response_model=schemas.Type, tags=["Types"])
def read_type(type_id: int, db: Session = Depends(get_db)):
    type = db.query(models.Type).filter(models.Type.id == type_id).first()
    if not type:
        raise HTTPException(status_code=404, detail="Type not found")
    return type

@app.delete("/types/{type_id}", tags=["Types"])
def delete_type(type_id: int, db: Session = Depends(get_db)):
    type = db.query(models.Type).filter(models.Type.id == type_id).first()
    if not type:
        raise HTTPException(status_code=404, detail="Type not found")
    db.delete(type)
    db.commit()
    return {"detail": "Type deleted successfully"}

# -----------------------
# Children
# -----------------------
@app.post("/children/", tags=["Children"])
def create_child(
    child: schemas.ChildCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    data = child.dict(exclude_unset=True)
    data["user_id"] = current_user.id
    db_child = models.Child(**data)
    db.add(db_child)
    db.commit()
    db.refresh(db_child)
    return db_child

@app.get("/children/", response_model=List[schemas.Child], tags=["Children"])
def read_children(skip: int = 0, limit: int = 10, db: Session = Depends(get_db)):
    children = db.query(models.Child).offset(skip).limit(limit).all()
    return children

@app.get("/children/{child_id}", response_model=schemas.Child, tags=["Children"])
def read_child(child_id: int, db: Session = Depends(get_db)):
    child = db.query(models.Child).filter(models.Child.id == child_id).first()
    if not child:
        raise HTTPException(status_code=404, detail="Child not found")
    return child

@app.patch("/children/{child_id}", tags=["Children"])
def update_child(child_id: int, child_update: schemas.ChildUpdate, db: Session = Depends(get_db)):
    db_child = db.query(models.Child).filter(models.Child.id == child_id).first()
    if not db_child:
        raise HTTPException(status_code=404, detail="Child not found")
    update_data = child_update.dict(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_child, key, value)
    db.commit()
    db.refresh(db_child)
    return db_child

@app.delete("/children/{child_id}", tags=["Children"])
def delete_child(child_id: int, db: Session = Depends(get_db)):
    child = db.query(models.Child).filter(models.Child.id == child_id).first()
    if not child:
        raise HTTPException(status_code=404, detail="Child not found")
    db.delete(child)
    db.commit()
    return {"detail": "Child deleted successfully"}

# -----------------------
# Deductions
# -----------------------
@app.post("/deductions/", tags=["Deductions"])
def create_deduction(
    deduction: schemas.DeductionCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    data = deduction.dict(exclude_unset=True)
    data["user_id"] = current_user.id
    db_deduction = models.Deduction(**data)
    db.add(db_deduction)
    db.commit()
    db.refresh(db_deduction)
    return db_deduction

@app.get("/deductions/", response_model=List[schemas.Deduction], tags=["Deductions"])
def read_deductions(skip: int = 0, limit: int = 10, db: Session = Depends(get_db)):
    deductions = db.query(models.Deduction).offset(skip).limit(limit).all()
    return deductions

@app.get("/deductions/{deduction_id}", response_model=schemas.Deduction, tags=["Deductions"])
def read_deduction(deduction_id: int, db: Session = Depends(get_db)):
    deduction = db.query(models.Deduction).filter(models.Deduction.deductionsid == deduction_id).first()    
    if not deduction:
        raise HTTPException(status_code=404, detail="Deduction not found")
    return deduction

@app.patch("/deductions/{deduction_id}", tags=["Deductions"])
def update_deduction(deduction_id: int, deduction_update: schemas.DeductionUpdate, db: Session = Depends(get_db)):
    db_deduction = db.query(models.Deduction).filter(models.Deduction.deductionsid == deduction_id).first()
    if not db_deduction:
        raise HTTPException(status_code=404, detail="Deduction not found")
    update_data = deduction_update.dict(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_deduction, key, value)
    db.commit()
    db.refresh(db_deduction)
    return db_deduction

@app.delete("/deductions/{deduction_id}", tags=["Deductions"])
def delete_deduction(deduction_id: int, db: Session = Depends(get_db)):
    deduction = db.query(models.Deduction).filter(models.Deduction.deductionsid == deduction_id).first()    
    if not deduction:
        raise HTTPException(status_code=404, detail="Deduction not found")
    db.delete(deduction)
    db.commit()
    return {"detail": "Deduction deleted successfully"}

# -----------------------
# Deductions Categories
# -----------------------
@app.post("/deduction-categories/", tags=["Deduction Categories"])
def create_deduction_category(category: schemas.DeductionCategoryCreate, db: Session = Depends(get_db)):
    db_category = models.DeductionCategory(**category.dict())
    db.add(db_category)
    db.commit()
    db.refresh(db_category)
    return db_category

@app.get("/deduction-categories/", response_model=List[schemas.DeductionCategory], tags=["Deduction Categories"])
def read_deduction_categories(skip: int = 0, limit: int = 10, db: Session = Depends(get_db)):
    categories = db.query(models.DeductionCategory).offset(skip).limit(limit).all()
    return categories

@app.get("/deduction-categories/{category_id}", response_model=schemas.DeductionCategory, tags=["Deduction Categories"])
def read_deduction_category(category_id: int, db: Session = Depends(get_db)):
    category = db.query(models.DeductionCategory).filter(models.DeductionCategory.categoryid == category_id).first()
    if not category:
        raise HTTPException(status_code=404, detail="Deduction Category not found")
    return category

@app.patch("/deduction-categories/{category_id}", tags=["Deduction Categories"])
def update_deduction_category(category_id: int, category_update: schemas.DeductionCategoryUpdate, db: Session = Depends(get_db)):
    db_category = db.query(models.DeductionCategory).filter(models.DeductionCategory.categoryid == category_id).first()
    if not db_category:
        raise HTTPException(status_code=404, detail="Deduction Category not found")
    update_data = category_update.dict(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_category, key, value)
    db.commit()
    db.refresh(db_category)
    return db_category

@app.delete("/deduction-categories/{category_id}", tags=["Deduction Categories"])
def delete_deduction_category(category_id: int, db: Session = Depends(get_db)):
    category = db.query(models.DeductionCategory).filter(models.DeductionCategory.categoryid == category_id).first()
    if not category:
        raise HTTPException(status_code=404, detail="Deduction Category not found")
    db.delete(category)
    db.commit()
    return {"detail": "Deduction Category deleted successfully"}
