from sqlalchemy import Column, Integer, String, Date, ForeignKey, Float, Enum
from sqlalchemy.orm import relationship
from database import Base
import enum

class Type(Base):
    __tablename__ = "types"
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(50))

    users = relationship("User", back_populates="type")  

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), nullable=False)
    username = Column(String(50), unique=True, index=True, nullable=False)
    hashed_password = Column(String(100), nullable=False)
    email = Column(String(100), unique=True, index=True, nullable=False)
    phone = Column(String(10), nullable=False)
    birthdate = Column(Date, nullable=False)
    status = Column(String(20), nullable=False)
    image = Column(String(255), nullable=True)  
    type_id = Column(Integer, ForeignKey("types.id"), nullable=False)
    type = relationship("Type", back_populates="users")  
    incomes = relationship("Income", back_populates="user", cascade="all, delete")
    deductions = relationship("Deduction", back_populates="user", foreign_keys="[Deduction.user_id]", cascade="all, delete")
    files = relationship("File", back_populates="user", cascade="all, delete")
    children = relationship("Child", back_populates="user", cascade="all, delete", foreign_keys="Child.user_id")



class Income(Base):
    __tablename__ = "incomes"
    id = Column(Integer, primary_key=True, index=True)
    salary = Column(Float)
    otherIncome = Column(Float)
    receivedDate = Column(Date)
    month = Column(Integer)
    year = Column(Integer)

    user_id = Column(Integer, ForeignKey("users.id"))
    user = relationship("User", back_populates="incomes")


class File(Base):
    __tablename__ = "files"
    id = Column(Integer, primary_key=True, index=True)
    file = Column(String(255))  # เก็บชื่อไฟล์หรือ path
    user_id = Column(Integer, ForeignKey("users.id"))
    user = relationship("User", back_populates="files")

# class TypeFile(Base):
#     __tablename__ = "type_files"
#     id = Column(Integer, primary_key=True, index=True)
#     type_id = Column(Integer, ForeignKey("types.id"))
#     file_id = Column(Integer, ForeignKey("files.id"))
#     type = relationship("Type", back_populates="files")
#     file = relationship("File", back_populates="types")

class Child(Base):
    __tablename__ = "children"
    id = Column(Integer, primary_key=True, index=True)
    yeardate = Column(Integer, nullable=False)
    user_id = Column(Integer, ForeignKey("users.id"))
    user = relationship("User", back_populates="children", foreign_keys=[user_id])

class GrouptypeEnum(enum.Enum):
    GROUP_A = "GROUP_A"
    GROUP_B = "GROUP_B"
    GROUP_C = "GROUP_C"

class Deduction(Base):
    __tablename__ = "deductions"
    deductionsid = Column(Integer, primary_key=True, index=True)  # เปลี่ยน id → deductionsid
    user_id = Column(Integer, ForeignKey("users.id"))
    categoryid = Column(Integer, ForeignKey("deduction_categories.categoryid"))
    total = Column(Float, nullable=False)
    user = relationship("User", back_populates="deductions", foreign_keys=[user_id])
    category = relationship("DeductionCategory", back_populates="deductions") 

class DeductionCategory(Base):
    __tablename__ = "deduction_categories"
    categoryid = Column(Integer, primary_key=True, index=True)
    name = Column(String(50), nullable=False)
    grouptype = Column(Enum(GrouptypeEnum), nullable=False)
    maxamount = Column(Float, nullable=True)
    description = Column(String(255), nullable=True)
    deductions = relationship("Deduction", back_populates="category")