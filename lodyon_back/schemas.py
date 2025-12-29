from pydantic import BaseModel, EmailStr
from typing import List, Optional
from datetime import date


# ======= Type =======
class TypeBase(BaseModel):
    name: str

class TypeCreate(TypeBase):
    pass

class Type(TypeBase):
    id: int
    users: List["User"] = []  # users ที่อยู่ใน type นี้

    class Config:
        orm_mode = True
        
#======= Deductions =======
class DeductionBase(BaseModel):
    categoryid: int
    total: float

class DeductionCreate(DeductionBase):
    pass

class Deduction(DeductionBase):
    deductionsid: int

    class Config:
        orm_mode = True
class DeductionUpdate(BaseModel):
    user_id: Optional[int] = None  # ต้องใช้ user_id ให้ตรงกับ models.py
    categoryid: Optional[int] = None
    total: Optional[float] = None

    class Config:
        orm_mode = True

#======= Deduction Category =======
class DeductionCategoryBase(BaseModel):
    name: str
    grouptype: str  # GrouptypeEnum เป็น Enum ใน SQLAlchemy, ใช้ str ใน schema
    maxamount: Optional[float] = None
    description: Optional[str] = None

class DeductionCategoryCreate(DeductionCategoryBase):
    pass

class DeductionCategory(DeductionCategoryBase):
    categoryid: int

    class Config:
        orm_mode = True

class DeductionCategoryUpdate(BaseModel):
    name: Optional[str] = None
    grouptype: Optional[str] = None
    maxamount: Optional[float] = None
    description: Optional[str] = None

    class Config:
        orm_mode = True

# ======= Income =======
class IncomeBase(BaseModel):
    salary: float
    otherIncome: float
    receivedDate: date
    month: int
    year: int

class IncomeCreate(IncomeBase):
    pass

class Income(IncomeBase):
    id: int
    user_id: int

    class Config:
        orm_mode = True
class IncomeUpdate(BaseModel):
    salary: Optional[float] = None
    otherIncome: Optional[float] = None
    receivedDate: Optional[date] = None
    month: Optional[int] = None
    year: Optional[int] = None

    class Config:
        orm_mode = True

# ======= File =======
class FileBase(BaseModel):
    file: str  # เก็บชื่อไฟล์หรือ path

class FileCreate(FileBase):
    pass

class File(FileBase):
    id: int
    user_id: int

    class Config:
        orm_mode = True
class FileUpdate(BaseModel):
    file: Optional[str] = None  

    class Config:
        orm_mode = True
# ======= Type File =======
class TypeFileBase(BaseModel):
    type_id: int
    file_id: int

class TypeFileCreate(TypeFileBase):
    pass

class TypeFile(TypeFileBase):
    id: int

    class Config:
        orm_mode = True

class TypeFileUpdate(BaseModel):
    type_id: Optional[int] = None
    file_id: Optional[int] = None

    class Config:
        orm_mode = True

#======= Children =======
class ChildBase(BaseModel):
    yeardate: int

class ChildCreate(ChildBase):
    pass

class Child(ChildBase):
    id: int
    user_id: int
    class Config:
        orm_mode = True

class ChildUpdate(BaseModel):
    yeardate: Optional[int] = None
    user_id: Optional[int] = None
    class Config:
        orm_mode = True
# ======= User =======
class UserBase(BaseModel):
    name: str
    username: str  # กลับมาใช้ username
    password: str
    email: EmailStr
    birthdate: date
    phone:str
    status: str
    image: Optional[str] = None  
    type_id: Optional[int] = None  # now optional
    
class UserOut(BaseModel):
    id: int
    name: str
    username: str
    email: EmailStr
    birthdate: date
    phone:str
    status: str
    type_id: Optional[int] = None  # now optional
    image: Optional[str] = None  
    types: Optional[Type] = None
    incomes: List[Income] = []
    deductions: List[Deduction] = []  # ใช้ string literal เพื่อหลีกเลี่ยงปัญหา forward reference
    files: List[File] = []
    children: List[Child] = []

    class Config:
        orm_mode = True

class UserCreate(UserBase):
    pass

class User(UserBase):
    id: int
    types: Optional[Type] = None
    incomes: List[Income] = []
    image: Optional[str] = None  
    deductions: List[Deduction] = []  # ใช้ string literal เช่นเดียวกัน
    files: List[File] = []

    class Config:
        orm_mode = True
class UserUpdate(BaseModel):
    name: Optional[str] = None
    email: Optional[str] = None
    password: Optional[str] = None
    username: Optional[str]  = None
    birthdate: Optional[date] = None
    phone: Optional[str] = None
    status: Optional[str] = None
    image: Optional[str] = None
    type_id: Optional[int] = None  

    class Config:
        orm_mode = True

Type.update_forward_refs()
User.update_forward_refs()
UserOut.update_forward_refs()

class Token(BaseModel):
    access_token: str
    token_type: str


class FileUploadResponse(BaseModel):
    id: int
    filename: str
    file_path: str


